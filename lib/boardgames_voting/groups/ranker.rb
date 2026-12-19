# frozen_string_literal: true

require_relative "scoring_rules"

module BoardgamesVoting
  module Groups
    class Ranker
      def initialize(rules: ScoringWeights.new.build_rules)
        @rules = rules
      end

      def rank(boardgames:, member_profiles:, last_played_by_game_id: {}, reference_date: Date.today)
        return [] if member_profiles.empty?

        context = build_context(member_profiles:, last_played_by_game_id:, reference_date:)
        boardgames
          .filter_map { |boardgame| build_ranked_boardgame(boardgame, context) }
          .sort_by { |entry| [-entry.score, -entry.compared_members_count, entry.boardgame.name] }
      end

      private

      def build_context(member_profiles:, last_played_by_game_id:, reference_date:)
        min_comparisons = find_min_comparisons(member_profiles)
        RankingContext.new(member_profiles:, min_comparisons:, last_played_by_game_id:, reference_date:)
      end

      def find_min_comparisons(member_profiles)
        positive_counts = member_profiles.flat_map do |profile|
          profile.ratings_by_game_id.values.filter_map do |rating|
            rating.comparisons if rating.comparisons.positive?
          end
        end
        positive_counts.min || 0
      end

      def build_ranked_boardgame(boardgame, context)
        compared_count = count_compared_members(boardgame.id, context.member_profiles)
        return nil if compared_count.zero?

        RankedBoardgame.new(
          boardgame:,
          score: calculate_score(boardgame.id, context),
          compared_members_count: compared_count,
          unplayed_members_count: count_unplayed_members(boardgame.id, context.member_profiles),
          total_members_count: context.member_profiles.size,
          last_played_on: context.last_played_by_game_id[boardgame.id]
        )
      end

      def calculate_score(boardgame_id, context)
        total = @rules.sum do |rule|
          rule.weight * rule.score_for(boardgame_id:, context:)
        end
        normalize_score(total)
      end

      def normalize_score(total)
        return total.to_i if total == total.to_i

        total.round(2)
      end

      def count_compared_members(boardgame_id, member_profiles)
        member_profiles.count do |profile|
          rating = profile.ratings_by_game_id[boardgame_id]
          !rating.nil? && rating.comparisons.positive?
        end
      end

      def count_unplayed_members(boardgame_id, member_profiles)
        member_profiles.count { |profile| profile.unplayed_game_ids.include?(boardgame_id) }
      end
    end
  end
end
