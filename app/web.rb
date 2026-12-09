# frozen_string_literal: true

require "sinatra/base"
require_relative "../lib/pairwise_voting"

module BoardgamesVoting
  class Web < Sinatra::Base
    # Sinatra paths & defaults
    set :root, File.expand_path("..", __dir__)
    set :views, File.expand_path("views", __dir__)
    set :games, [
      { id: 1, name: "Wingspan" },
      { id: 2, name: "Azul" },
      { id: 3, name: "Brass: Birmingham" }
    ]
    set :votes, []

    helpers do
      def h(text)
        Rack::Utils.escape_html(text.to_s)
      end

      def games_by_id
        settings.games.to_h { |game| [game[:id], game] }
      end

      def voting_engine
        PairwiseVoting::Engine.new(
          item_ids: settings.games.map { |game| game[:id] },
          votes: settings.votes
        )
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

    get "/" do
      redirect "/vote"
    end

    get "/vote" do
      matchup = voting_engine.next_matchup
      if matchup
        by_id = games_by_id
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

      voting_engine.vote(matchup:, outcome:)
      redirect "/vote"
    end

    get "/rankings" do
      by_id = games_by_id
      @ranked_games = voting_engine.rankings.map do |rating|
        by_id[rating.item_id].merge(score: rating.score, comparisons: rating.comparisons)
      end

      erb :rankings
    end
  end
end
