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

    # Scoring rule adjusting a game's score based on how many selected participants
    # have marked it unplayed, scaled by min_comparisons to stay proportional to
    # NormalizedPreferenceSumRule. Negative weights penalize unplayed games; positive
    # weights boost them so groups can discover games not everyone has tried yet.
    class UnplayedMembersRule
      attr_reader :weight

      def initialize(weight: 0.0)
        @weight = weight
      end

      def score_for(boardgame_id:, context:)
        return 0.0 if context.min_comparisons.zero? || @weight.zero?

        unplayed_count = context.member_profiles.count do |profile|
          profile.unplayed_game_ids.include?(boardgame_id)
        end
        unplayed_count * context.min_comparisons.to_f
      end
    end

    class ScoringWeights < Data.define(:preference_weight, :unplayed_weight)
      DEFAULT_PREFERENCE_WEIGHT = 1.0
      PREFERENCE_RANGE = (0.0..2.0)
      DEFAULT_UNPLAYED_WEIGHT = 0.0
      UNPLAYED_RANGE = (-2.0..2.0)

      def self.from_params(params)
        new(
          preference_weight: parse_weight(params[:preference_weight], DEFAULT_PREFERENCE_WEIGHT, PREFERENCE_RANGE),
          unplayed_weight: parse_weight(params[:unplayed_weight], DEFAULT_UNPLAYED_WEIGHT, UNPLAYED_RANGE)
        )
      end

      def self.parse_weight(raw_value, default_value, allowed_range)
        stripped = raw_value.to_s.strip
        return default_value if stripped.empty?

        Float(stripped).clamp(allowed_range).round(2)
      rescue ArgumentError
        default_value
      end

      def initialize(preference_weight: DEFAULT_PREFERENCE_WEIGHT, unplayed_weight: DEFAULT_UNPLAYED_WEIGHT)
        super
      end

      def default?
        preference_weight == DEFAULT_PREFERENCE_WEIGHT && unplayed_weight == DEFAULT_UNPLAYED_WEIGHT
      end

      def build_rules
        [
          NormalizedPreferenceSumRule.new(weight: preference_weight),
          UnplayedMembersRule.new(weight: unplayed_weight)
        ]
      end
    end
  end
end
