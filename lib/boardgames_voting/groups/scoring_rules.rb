# frozen_string_literal: true

require "date"

module BoardgamesVoting
  module Groups
    MemberProfile = Data.define(:user_id, :ratings_by_game_id, :unplayed_game_ids, :total_comparisons) do
      def initialize(user_id:, ratings_by_game_id:, unplayed_game_ids:, total_comparisons: nil)
        computed_total = if total_comparisons.nil?
                           ratings_by_game_id.values.sum(&:comparisons) / 2.0
                         else
                           total_comparisons
                         end
        super(user_id:, ratings_by_game_id:, unplayed_game_ids:, total_comparisons: computed_total)
      end
    end

    RankingContext = Data.define(:member_profiles, :min_comparisons, :last_played_by_game_id, :reference_date) do
      def initialize(member_profiles:, min_comparisons:, last_played_by_game_id: {}, reference_date: Date.today)
        super
      end
    end

    RankedBoardgame = Data.define(
      :boardgame,
      :score,
      :compared_members_count,
      :unplayed_members_count,
      :total_members_count,
      :last_played_on
    ) do
      def initialize(last_played_on: nil, **attributes)
        super(**attributes, last_played_on:)
      end
    end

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

    # Scoring rule rewarding participants who have compared more games overall.
    # Combined with NormalizedPreferenceSumRule (default 1.0), each member's
    # effective preference multiplier grows smoothly from 1.0x as
    # (1.0 + weight * log10(1 + total_comparisons)).
    class VoteActivityBoostRule
      attr_reader :weight

      def initialize(weight: 0.0)
        @weight = weight
      end

      def score_for(boardgame_id:, context:)
        return 0.0 if context.min_comparisons.zero? || @weight.zero?

        context.member_profiles.sum do |profile|
          boost_for_member(profile, boardgame_id, context.min_comparisons)
        end
      end

      private

      def boost_for_member(profile, boardgame_id, min_comparisons)
        rating = profile.ratings_by_game_id[boardgame_id]
        return 0.0 unless rating&.comparisons&.positive?

        normalized = (rating.score.to_f / rating.comparisons) * min_comparisons
        normalized * Math.log10(1 + profile.total_comparisons)
      end
    end

    # Scoring rule applying a smooth cooldown penalty to recently played games so
    # groups naturally rotate through favorites. Unlogged games return 0.0; a game
    # played today gets -1.0 * min_comparisons, halving at 14 days and fading to 0.
    class PlayRecencyRule
      HALF_LIFE_DAYS = 14.0

      attr_reader :weight

      def initialize(weight: 0.5)
        @weight = weight
      end

      def score_for(boardgame_id:, context:)
        return 0.0 if context.min_comparisons.zero? || @weight.zero?

        last_played_on = context.last_played_by_game_id[boardgame_id]
        return 0.0 unless last_played_on

        days_since = [(context.reference_date - last_played_on).to_i, 0].max
        -context.min_comparisons.to_f / (1.0 + (days_since / HALF_LIFE_DAYS))
      end
    end

    class ScoringWeights < Data.define(
      :preference_weight,
      :unplayed_weight,
      :vote_boost_weight,
      :play_recency_weight
    )
      DEFAULT_PREFERENCE_WEIGHT = 1.0
      PREFERENCE_RANGE = (0.0..2.0)
      DEFAULT_UNPLAYED_WEIGHT = 0.0
      UNPLAYED_RANGE = (-2.0..2.0)
      DEFAULT_VOTE_BOOST_WEIGHT = 0.0
      VOTE_BOOST_RANGE = (0.0..2.0)
      DEFAULT_PLAY_RECENCY_WEIGHT = 0.5
      PLAY_RECENCY_RANGE = (0.0..2.0)

      def self.from_params(params)
        new(
          preference_weight: parse_weight(params[:preference_weight], DEFAULT_PREFERENCE_WEIGHT, PREFERENCE_RANGE),
          unplayed_weight: parse_weight(params[:unplayed_weight], DEFAULT_UNPLAYED_WEIGHT, UNPLAYED_RANGE),
          vote_boost_weight: parse_weight(params[:vote_boost_weight], DEFAULT_VOTE_BOOST_WEIGHT, VOTE_BOOST_RANGE),
          play_recency_weight: parse_weight(
            params[:play_recency_weight], DEFAULT_PLAY_RECENCY_WEIGHT, PLAY_RECENCY_RANGE
          )
        )
      end

      def self.parse_weight(raw_value, default_value, allowed_range)
        stripped = raw_value.to_s.strip
        return default_value if stripped.empty?

        Float(stripped).clamp(allowed_range).round(2)
      rescue ArgumentError
        default_value
      end

      def initialize(
        preference_weight: DEFAULT_PREFERENCE_WEIGHT,
        unplayed_weight: DEFAULT_UNPLAYED_WEIGHT,
        vote_boost_weight: DEFAULT_VOTE_BOOST_WEIGHT,
        play_recency_weight: DEFAULT_PLAY_RECENCY_WEIGHT
      )
        super
      end

      def default?
        preference_weight == DEFAULT_PREFERENCE_WEIGHT &&
          unplayed_weight == DEFAULT_UNPLAYED_WEIGHT &&
          vote_boost_weight == DEFAULT_VOTE_BOOST_WEIGHT &&
          play_recency_weight == DEFAULT_PLAY_RECENCY_WEIGHT
      end

      def build_rules
        [
          NormalizedPreferenceSumRule.new(weight: preference_weight),
          VoteActivityBoostRule.new(weight: vote_boost_weight),
          UnplayedMembersRule.new(weight: unplayed_weight),
          PlayRecencyRule.new(weight: play_recency_weight)
        ]
      end
    end
  end
end
