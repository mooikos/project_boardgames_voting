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
          @unplayed_notice = session.delete(:unplayed_notice)
          assign_rankings(settings.boardgames_repo.all)
          erb :rankings
        rescue PairwiseVoting::InsufficientItemsError
          @insufficient_games = true
          @ranked_games = []
          @unplayed_games = []
          erb :rankings
        end

        private

        def assign_rankings(games)
          engine = voting_engine(games.map(&:id))
          by_id = games_by_id(games)
          @ranked_games = build_ranked_entries(engine.rankings, by_id)
          @unplayed_games = games.select { |game| engine.excluded_item_ids.include?(game.id) }
        end

        def build_ranked_entries(ratings, by_id)
          ratings
            .select { |rating| rating.comparisons.positive? }
            .map { |rating| { game: by_id[rating.item_id], score: rating.score, comparisons: rating.comparisons } }
        end
      end
    end
  end
end
