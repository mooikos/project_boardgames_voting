# frozen_string_literal: true

module BoardgamesVoting
  module Routes
    module Rankings
      def self.registered(app)
        app.helpers Helpers

        app.before("/rankings") { require_login! }
        app.get("/rankings") { rankings_get }
      end

      module Helpers
        def rankings_get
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
      end
    end
  end
end
