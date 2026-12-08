# frozen_string_literal: true

require "sinatra/base"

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
    end

    get "/" do
      redirect "/vote"
    end

    get "/vote" do
      if settings.games.size < 2
        @insufficient_games = true
      else
        compared_pairs = settings.votes.map { |vote| Set[vote[:winner_id], vote[:loser_id]] }.to_set
        uncompared_pairs = settings.games.combination(2).reject do |left, right|
          compared_pairs.include?(Set[left[:id], right[:id]])
        end

        @left_game, @right_game = uncompared_pairs.sample
      end

      erb :vote
    end

    post "/vote" do
      left_id = Integer(params[:left_id], 10)
      right_id = Integer(params[:right_id], 10)

      winner_id, loser_id =
        if params[:direction].to_s == "left"
          [left_id, right_id]
        else
          [right_id, left_id]
        end

      settings.votes << { winner_id: winner_id, loser_id: loser_id }
      redirect "/vote"
    end

    get "/rankings" do
      scores = Hash.new(0)
      comparisons = Hash.new(0)

      settings.votes.each do |vote|
        scores[vote[:winner_id]] += 1
        scores[vote[:loser_id]] -= 1
        comparisons[vote[:winner_id]] += 1
        comparisons[vote[:loser_id]] += 1
      end

      @ranked_games = settings.games
        .map { |game| game.merge(score: scores[game[:id]], comparisons: comparisons[game[:id]]) }
        .sort_by { |game| [-game[:score], game[:name]] }

      erb :rankings
    end
  end
end
