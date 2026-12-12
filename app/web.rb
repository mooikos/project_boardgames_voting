# frozen_string_literal: true

require "sinatra/base"
require_relative "../config/database"
require_relative "../lib/boardgames_voting/bgg/client"
require_relative "../lib/boardgames_voting/boardgames/repository"
require_relative "../lib/pairwise_voting"
require_relative "routes/bgg"
require_relative "routes/catalog"
require_relative "routes/rankings"
require_relative "routes/voting"

module BoardgamesVoting
  class Web < Sinatra::Base
    # Sinatra paths & defaults
    set :root, File.expand_path("..", __dir__)
    set :views, File.expand_path("views", __dir__)
    set :public_folder, File.expand_path("../public", __dir__)
    set :show_exceptions, false
    set :votes, []

    def self.db
      @db ||= BoardgamesVoting::Database.connection
    end

    def self.boardgames_repo
      @boardgames_repo ||= BoardgamesVoting::Boardgames::Repository.new(db)
    end

    def self.bgg_client
      @bgg_client ||= BoardgamesVoting::Bgg::Client.new
    end

    register Routes::Bgg
    register Routes::Catalog
    register Routes::Rankings
    register Routes::Voting

    helpers do
      def h(text)
        Rack::Utils.escape_html(text.to_s)
      end

      def games_by_id(games)
        games.to_h { |game| [game.id, game] }
      end

      def voting_engine(item_ids)
        PairwiseVoting::Engine.new(item_ids:, votes: settings.votes)
      end

      def render_error(status_code:, title:, message:)
        status status_code
        @error_title = title
        @error_message = message
        erb :error
      end
    end

    get "/up" do
      settings.db.test_connection
      status 200
      content_type :text
      "ok"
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
