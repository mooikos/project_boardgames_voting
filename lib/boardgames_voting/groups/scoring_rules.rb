# frozen_string_literal: true

module BoardgamesVoting
  module Groups
    MemberProfile = Data.define(:user_id, :ratings_by_game_id, :unplayed_game_ids)
    RankingContext = Data.define(:member_profiles, :min_comparisons)
    RankedBoardgame = Data.define(
      :boardgame,
      :score,
      :compared_members_count,
      :unplayed_members_count,
      :total_members_count
    )

    # Default scoring rule normalizing each member's preference rate against the
    # group's ranking-wide minimum comparison count so heavy voters do not dominate.
    class NormalizedPreferenceSumRule
      attr_reader :weight

      def initialize(weight: 1)
        @weight = weight
      end

      def score_for(boardgame_id:, context:)
        return 0.0 if context.min_comparisons.zero?

        context.member_profiles.sum do |profile|
          normalized_member_score(profile.ratings_by_game_id[boardgame_id], context.min_comparisons)
        end
      end

      private

      def normalized_member_score(rating, min_comparisons)
        return 0.0 unless rating&.comparisons&.positive?

        (rating.score.to_f / rating.comparisons) * min_comparisons
      end
    end
  end
end
