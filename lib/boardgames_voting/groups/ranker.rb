# frozen_string_literal: true

require_relative "scoring_rules"

module BoardgamesVoting
  module Groups
    class Ranker
      def initialize(rules: [PreferenceSumRule.new])
        @rules = rules
      end

      def rank(boardgames:, member_profiles:)
        return [] if member_profiles.empty?

        boardgames
          .filter_map { |boardgame| build_ranked_boardgame(boardgame, member_profiles) }
          .sort_by { |entry| [-entry.score, -entry.compared_members_count, entry.boardgame.name] }
      end

      private

      def build_ranked_boardgame(boardgame, member_profiles)
        compared_count = count_compared_members(boardgame.id, member_profiles)
        return nil if compared_count.zero?

        RankedBoardgame.new(
          boardgame:,
          score: calculate_score(boardgame.id, member_profiles),
          compared_members_count: compared_count,
          unplayed_members_count: count_unplayed_members(boardgame.id, member_profiles),
          total_members_count: member_profiles.size
        )
      end

      def calculate_score(boardgame_id, member_profiles)
        total = @rules.sum do |rule|
          rule.weight * rule.score_for(boardgame_id:, member_profiles:)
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
