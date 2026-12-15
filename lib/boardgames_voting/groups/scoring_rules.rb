# frozen_string_literal: true

module BoardgamesVoting
  module Groups
    MemberProfile = Data.define(:user_id, :ratings_by_game_id, :unplayed_game_ids)
    RankedBoardgame = Data.define(
      :boardgame,
      :score,
      :compared_members_count,
      :unplayed_members_count,
      :total_members_count
    )

    # Default scoring rule summing every group member's personal preference score.
    class PreferenceSumRule
      attr_reader :weight

      def initialize(weight: 1)
        @weight = weight
      end

      def score_for(boardgame_id:, member_profiles:)
        member_profiles.sum do |profile|
          rating = profile.ratings_by_game_id[boardgame_id]
          if rating
            rating.score
          else
            0
          end
        end
      end
    end
  end
end
