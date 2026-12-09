# frozen_string_literal: true

require "sinatra/base"
require_relative "../config/database"
require_relative "../lib/boardgames_voting/boardgames/repository"
require_relative "../lib/pairwise_voting"

module BoardgamesVoting
  class Web < Sinatra::Base
    # Sinatra paths & defaults
    set :root, File.expand_path("..", __dir__)
    set :views, File.expand_path("views", __dir__)
    set :show_exceptions, false
    set :db, -> { BoardgamesVoting::Database.connect }
    set :boardgames_repo, -> { BoardgamesVoting::Boardgames::Repository.new(settings.db) }
    set :votes, []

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

      def parse_outcome(raw_direction)
        case raw_direction.to_s
        when "left"
          :left
        when "right"
          :right
        end
      end
    end

    get "/up" do
      settings.db.test_connection
      status 200
      content_type :text
      "ok"
    end

    get "/" do
      redirect "/vote"
    end

    get "/vote" do
      games = settings.boardgames_repo.all
      matchup = voting_engine(games.map(&:id)).next_matchup
      if matchup
        by_id = games_by_id(games)
        @left_game = by_id[matchup.left_id]
        @right_game = by_id[matchup.right_id]
      end

      erb :vote
    rescue PairwiseVoting::InsufficientItemsError
      @insufficient_games = true
      erb :vote
    end

    post "/vote" do
      left_id = Integer(params[:left_id], 10)
      right_id = Integer(params[:right_id], 10)
      matchup = PairwiseVoting::Matchup.new(left_id:, right_id:)
      outcome = parse_outcome(params[:direction])

      voting_engine(settings.boardgames_repo.all_ids).vote(matchup:, outcome:)
      redirect "/vote"
    rescue ArgumentError, PairwiseVoting::Error
      redirect "/vote"
    end

    get "/rankings" do
      games = settings.boardgames_repo.all
      by_id = games_by_id(games)
      @ranked_games = voting_engine(games.map(&:id)).rankings.map do |rating|
        { game: by_id[rating.item_id], score: rating.score, comparisons: rating.comparisons }
      end

      erb :rankings
    rescue PairwiseVoting::InsufficientItemsError
      @ranked_games = []
      erb :rankings
    end

    not_found do
      @error_title = "Page not found"
      @error_message = "The page you requested could not be found."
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
