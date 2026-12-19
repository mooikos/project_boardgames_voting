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
          @metadata_filter = BoardgamesVoting::Boardgames::MetadataFilter.from_params(params)
          assign_rankings(settings.boardgames_repo.all_ids)
          erb :rankings
        rescue PairwiseVoting::InsufficientItemsError
          @insufficient_games = true
          @total_ranked_count = 0
          @ranked_games = []
          @unplayed_games = []
          erb :rankings
        end

        private

        def assign_rankings(item_ids)
          engine = voting_engine(item_ids)
          compared_ratings = engine.rankings.select { |rating| rating.comparisons.positive? }
          unplayed_ids = engine.excluded_item_ids.to_a
          by_id = load_rankings_games(compared_ratings, unplayed_ids)
          assign_filtered_rankings(compared_ratings, by_id)
          @unplayed_games = unplayed_ids.filter_map { |id| by_id[id] }.sort_by(&:name)
        end

        def assign_filtered_rankings(compared_ratings, by_id)
          all_ranked = build_ranked_entries(compared_ratings, by_id)
          @total_ranked_count = all_ranked.size
          @ranked_games = all_ranked.select { |entry| @metadata_filter.matches?(entry[:game]) }
        end

        def load_rankings_games(compared_ratings, unplayed_ids)
          ids = compared_ratings.map(&:item_id) + unplayed_ids
          expanded = settings.users_owned_repo.expanded_max_players_for_user(current_user.id)
          games = settings.boardgames_repo.find_by_ids(ids).map do |game|
            game.with_expanded_max_players(expanded[game.id])
          end
          games_by_id(games)
        end

        def build_ranked_entries(ratings, by_id)
          ratings.map { |rating| { game: by_id[rating.item_id], score: rating.score, comparisons: rating.comparisons } }
        end
      end
    end
  end
end
