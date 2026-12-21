# frozen_string_literal: true

require "rack/protection"
require "rack/session"
require "securerandom"
require "sinatra/base"
require_relative "../config/database"
require_relative "../lib/boardgames_voting/auth/authenticator"
require_relative "../lib/boardgames_voting/bgg/client"
require_relative "../lib/boardgames_voting/bgg/rate_limiter"
require_relative "../lib/boardgames_voting/boardgames/metadata_filter"
require_relative "../lib/boardgames_voting/boardgames/repository"
require_relative "../lib/boardgames_voting/group_invitations/repository"
require_relative "../lib/boardgames_voting/group_plays/repository"
require_relative "../lib/boardgames_voting/groups/ranker"
require_relative "../lib/boardgames_voting/groups/recommender_guide_sandbox"
require_relative "../lib/boardgames_voting/groups/repository"
require_relative "../lib/boardgames_voting/operator_info"
require_relative "../lib/boardgames_voting/security/csrf_protection"
require_relative "../lib/boardgames_voting/signup_invite_codes/repository"
require_relative "../lib/boardgames_voting/users/repository"
require_relative "../lib/boardgames_voting/users_owned/repository"
require_relative "../lib/boardgames_voting/users_unplayed/repository"
require_relative "../lib/boardgames_voting/votes/repository"
require_relative "../lib/pairwise_voting"
require_relative "routes/bgg"
require_relative "routes/boardgames"
require_relative "routes/group_invitations"
require_relative "routes/group_memberships"
require_relative "routes/group_plays"
require_relative "routes/group_recommender"
require_relative "routes/groups"
require_relative "routes/legal"
require_relative "routes/privacy"
require_relative "routes/rankings"
require_relative "routes/sessions"
require_relative "routes/users"
require_relative "routes/users_group_invitations"
require_relative "routes/users_owned"
require_relative "routes/users_unplayed"
require_relative "routes/votes"

module BoardgamesVoting
  module WebDependencies
    def db
      @db ||= BoardgamesVoting::Database.connection
    end

    def boardgames_repo
      @boardgames_repo ||= BoardgamesVoting::Boardgames::Repository.new(db)
    end

    def groups_repo
      @groups_repo ||= BoardgamesVoting::Groups::Repository.new(db)
    end

    def group_invitations_repo
      @group_invitations_repo ||= BoardgamesVoting::GroupInvitations::Repository.new(db)
    end

    def group_plays_repo
      @group_plays_repo ||= BoardgamesVoting::GroupPlays::Repository.new(db)
    end

    def group_ranker
      @group_ranker ||= BoardgamesVoting::Groups::Ranker.new
    end

    def bgg_client
      @bgg_client ||= BoardgamesVoting::Bgg::Client.new
    end

    def bgg_rate_limiter
      @bgg_rate_limiter ||= BoardgamesVoting::Bgg::RateLimiter.new
    end

    def users_repo
      @users_repo ||= BoardgamesVoting::Users::Repository.new(db)
    end

    def signup_invite_codes_repo
      @signup_invite_codes_repo ||= BoardgamesVoting::SignupInviteCodes::Repository.new(db)
    end

    def require_signup_invite?
      ENV["REQUIRE_SIGNUP_INVITE"] == "true"
    end

    def users_owned_repo
      @users_owned_repo ||= BoardgamesVoting::UsersOwned::Repository.new(db)
    end

    def users_unplayed_repo
      @users_unplayed_repo ||= BoardgamesVoting::UsersUnplayed::Repository.new(db)
    end

    def votes_repo
      @votes_repo ||= BoardgamesVoting::Votes::Repository.new(db)
    end

    def authenticator
      @authenticator ||= BoardgamesVoting::Auth::Authenticator.new(users_repo:)
    end
  end

  module WebHelpers
    SECURITY_HEADERS = {
      "x-content-type-options" => "nosniff",
      "x-frame-options" => "DENY",
      "referrer-policy" => "strict-origin-when-cross-origin",
      "content-security-policy" => [
        "default-src 'self'",
        "img-src 'self' https://cf.geekdo-images.com data:",
        "object-src 'none'",
        "base-uri 'self'",
        "frame-ancestors 'none'",
        "form-action 'self'"
      ].join("; ")
    }.freeze

    def h(text)
      Rack::Utils.escape_html(text.to_s)
    end

    def csrf_token
      Rack::Protection::AuthenticityToken.token(session)
    end

    def csrf_input
      %(<input type="hidden" name="authenticity_token" value="#{h(csrf_token)}">)
    end

    def parse_positive_int(raw_value)
      parsed = Integer(raw_value.to_s.strip, 10)
      return parsed if parsed.positive?

      nil
    rescue ArgumentError
      nil
    end

    def games_by_id(games)
      games.to_h { |game| [game.id, game] }
    end

    def voting_engine(item_ids)
      user_votes = settings.votes_repo.for_voter(current_user.id)
      excluded_item_ids = settings.users_unplayed_repo.boardgame_ids_for_user(current_user.id)
      PairwiseVoting::Engine.new(item_ids:, votes: user_votes, excluded_item_ids:)
    end

    def render_error(status_code:, title:, message:)
      status status_code
      @error_title = title
      @error_message = message
      erb :error
    end

    def game_metadata_parts(game)
      players_label = format_players_range(game.min_players, game.max_players)
      players_label = "#{players_label} (w/ expansion)" if players_label && game.expanded_players
      [
        players_label,
        format_playtime_range(game.min_playtime, game.max_playtime),
        format_complexity_label(game.complexity)
      ].compact
    end

    def format_players_range(min_players, max_players)
      return nil unless min_players || max_players
      return "#{min_players} player(s)" if min_players == max_players
      return "#{min_players}–#{max_players} players" if min_players && max_players

      "#{min_players || max_players}+ players"
    end

    def format_playtime_range(min_playtime, max_playtime)
      return nil unless min_playtime || max_playtime
      return "#{min_playtime} min" if min_playtime == max_playtime
      return "#{min_playtime}–#{max_playtime} min" if min_playtime && max_playtime

      "#{min_playtime || max_playtime} min"
    end

    def format_complexity_label(complexity)
      return nil unless complexity

      "Complexity #{format('%.1f', complexity)}/5"
    end

    def pending_invitations_count
      return 0 unless current_user
      return @pending_invitations_count unless @pending_invitations_count.nil?

      @pending_invitations_count = settings.group_invitations_repo.count_for_invitee(current_user.id)
    end
  end

  class Web < Sinatra::Base
    extend WebDependencies

    # Sinatra paths & defaults
    set :root, File.expand_path("..", __dir__)
    set :views, File.expand_path("views", __dir__)
    set :public_folder, File.expand_path("../public", __dir__)
    set :show_exceptions, false
    enable :method_override

    def self.session_secret
      configured = ENV.fetch("SESSION_SECRET", "")
      return configured unless configured.empty?
      raise "SESSION_SECRET must be set in production" if production?

      @session_secret ||= SecureRandom.hex(64)
    end

    SESSION_MAX_AGE_SECONDS = 30 * 24 * 60 * 60

    use Rack::Session::Cookie,
        key: "boardgames_voting.session",
        httponly: true,
        same_site: :lax,
        secure: production?,
        expire_after: SESSION_MAX_AGE_SECONDS,
        secret: session_secret
    use Security::CsrfProtection

    register Routes::Bgg
    register Routes::Boardgames
    register Routes::GroupInvitations
    register Routes::GroupMemberships
    register Routes::GroupPlays
    register Routes::GroupRecommender
    register Routes::Groups
    register Routes::Legal
    register Routes::Privacy
    register Routes::Rankings
    register Routes::Sessions
    register Routes::Users
    register Routes::UsersGroupInvitations
    register Routes::UsersOwned
    register Routes::UsersUnplayed
    register Routes::Votes

    helpers WebHelpers

    after do
      WebHelpers::SECURITY_HEADERS.each { |key, value| headers[key] ||= value }
    end

    get "/up" do
      settings.db.test_connection
      status 200
      content_type :text
      "ok"
    end

    get "/" do
      redirect "/votes/new" if current_user

      erb :home
    end

    not_found do
      @error_title ||= "Page not found"
      @error_message ||= "The page you requested could not be found."
      erb :error
    end

    error do
      err = env["sinatra.error"]
      warn("[BoardgamesVoting] #{err.class}: #{err.message}") if err && !settings.test?

      status 500
      @error_title = "Something went wrong"
      @error_message = "An unexpected error occurred. Please try again later."
      erb :error
    end
  end
end
