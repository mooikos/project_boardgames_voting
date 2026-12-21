# frozen_string_literal: true

require "date"
require_relative "../../pairwise_voting"
require_relative "ranker"

module BoardgamesVoting
  module Groups
    SamplePlayer = Data.define(:id, :display_name, :role_label, :total_comparisons)
    SampleGame = Data.define(:id, :name, :summary, :last_played_days_ago, :last_played_player_ids)
    ScoreBreakdown = Data.define(:preference, :vote_boost, :unplayed, :play_recency, :total)
    SandboxEntry = Data.define(:ranked, :breakdown)
    SandboxResult = Data.define(
      :players,
      :selected_player_ids,
      :games,
      :ratings_by_player,
      :unplayed_by_player,
      :min_comparisons,
      :entries,
      :scoring_weights,
      :reference_date
    )

    module RecommenderGuideSampleData
      PLAYERS = [
        SamplePlayer.new(id: 1, display_name: "Alice", role_label: "Heavy voter", total_comparisons: 40),
        SamplePlayer.new(id: 2, display_name: "Bob", role_label: "Regular voter", total_comparisons: 15),
        SamplePlayer.new(id: 3, display_name: "Carol", role_label: "Casual voter", total_comparisons: 6),
        SamplePlayer.new(id: 4, display_name: "Dave", role_label: "New voter", total_comparisons: 3)
      ].freeze

      GAMES = [
        SampleGame.new(
          id: 1,
          name: "Meadows & Mills",
          summary: "Crowd favorite, played 2 days ago by Alice & Bob",
          last_played_days_ago: 2,
          last_played_player_ids: [1, 2].freeze
        ),
        SampleGame.new(
          id: 2,
          name: "Harbor Traders",
          summary: "Strong favorite, never logged",
          last_played_days_ago: nil,
          last_played_player_ids: [].freeze
        ),
        SampleGame.new(
          id: 3,
          name: "Clockwork Guild",
          summary: "Loved by active voters Alice & Bob",
          last_played_days_ago: nil,
          last_played_player_ids: [].freeze
        ),
        SampleGame.new(
          id: 4,
          name: "Starlight Express",
          summary: "Liked by Alice & Bob; marked unplayed by Carol & Dave",
          last_played_days_ago: nil,
          last_played_player_ids: [].freeze
        ),
        SampleGame.new(
          id: 5,
          name: "Lantern Market",
          summary: "Loved by Carol & Dave; played 14 days ago (half-life)",
          last_played_days_ago: 14,
          last_played_player_ids: [1, 2, 3, 4].freeze
        ),
        SampleGame.new(
          id: 6,
          name: "Timberline",
          summary: "Loved by Carol & Dave; played yesterday by Carol & Dave",
          last_played_days_ago: 1,
          last_played_player_ids: [3, 4].freeze
        )
      ].freeze

      RAW_RATINGS = {
        1 => { 1 => [9, 10], 2 => [8, 10], 3 => [10, 10], 4 => [8, 10], 5 => [3, 10] },
        2 => { 1 => [5, 6], 2 => [5, 6], 3 => [5, 6], 4 => [4, 6], 5 => [3, 6] },
        3 => { 1 => [3, 4], 2 => [3, 4], 3 => [2, 4], 5 => [4, 4], 6 => [3, 4] },
        4 => { 1 => [2, 3], 2 => [1, 2], 5 => [2, 2], 6 => [2, 2] }
      }.freeze

      UNPLAYED_BY_PLAYER = {
        1 => Set.new.freeze,
        2 => Set[6].freeze,
        3 => Set[4].freeze,
        4 => Set[4].freeze
      }.freeze

      def self.ratings_by_player
        RAW_RATINGS.transform_values do |game_scores|
          game_scores.transform_keys(&:itself).to_h do |game_id, (score, comparisons)|
            [game_id, PairwiseVoting::Rating.new(item_id: game_id, score:, comparisons:)]
          end
        end
      end
    end

    # Stateless in-memory worked example for /groups/:group_id/recommender/guide.
    # Always delegates directly to Groups::Ranker and ScoringWeights#build_rules
    # so interactive examples stay 100% consistent with live scoring logic.
    class RecommenderGuideSandbox
      def self.evaluate(participant_ids: nil, scoring_weights: ScoringWeights.new, reference_date: Date.today)
        new(participant_ids:, scoring_weights:, reference_date:).evaluate
      end

      def initialize(participant_ids: nil, scoring_weights: ScoringWeights.new, reference_date: Date.today)
        @scoring_weights = scoring_weights
        @reference_date = reference_date
        @ratings_by_player = RecommenderGuideSampleData.ratings_by_player
        @selected_player_ids = resolve_selected_ids(participant_ids)
      end

      def evaluate
        profiles = build_selected_profiles
        last_played = build_last_played_map
        context = build_context(profiles:, last_played:)
        rules = @scoring_weights.build_rules
        ranked_games = rank_sample_games(rules:, profiles:, last_played:)
        build_result(ranked_games:, rules:, context:)
      end

      private

      def resolve_selected_ids(participant_ids)
        all_ids = RecommenderGuideSampleData::PLAYERS.map(&:id)
        return all_ids.to_set if participant_ids.nil?

        valid_ids = all_ids.to_set
        Array(participant_ids).select { |id| valid_ids.include?(id) }.to_set
      end

      def build_selected_profiles
        RecommenderGuideSampleData::PLAYERS.filter_map do |player|
          next unless @selected_player_ids.include?(player.id)

          MemberProfile.new(
            user_id: player.id,
            ratings_by_game_id: @ratings_by_player.fetch(player.id),
            unplayed_game_ids: RecommenderGuideSampleData::UNPLAYED_BY_PLAYER.fetch(player.id),
            total_comparisons: player.total_comparisons
          )
        end
      end

      def build_last_played_map
        RecommenderGuideSampleData::GAMES.each_with_object({}) do |game, map|
          next unless game.last_played_days_ago
          next unless game.last_played_player_ids.any? { |id| @selected_player_ids.include?(id) }

          map[game.id] = @reference_date - game.last_played_days_ago
        end
      end

      def build_context(profiles:, last_played:)
        positive_counts = profiles.flat_map do |profile|
          profile.ratings_by_game_id.values.filter_map { |rating| rating.comparisons if rating.comparisons.positive? }
        end
        RankingContext.new(
          member_profiles: profiles,
          min_comparisons: positive_counts.min || 0,
          last_played_by_game_id: last_played,
          reference_date: @reference_date
        )
      end

      def rank_sample_games(rules:, profiles:, last_played:)
        Ranker.new(rules:).rank(
          boardgames: RecommenderGuideSampleData::GAMES,
          member_profiles: profiles,
          last_played_by_game_id: last_played,
          reference_date: @reference_date
        )
      end

      def build_result(ranked_games:, rules:, context:)
        entries = build_entries(ranked_games:, rules:, context:)
        SandboxResult.new(
          players: RecommenderGuideSampleData::PLAYERS, selected_player_ids: @selected_player_ids,
          games: RecommenderGuideSampleData::GAMES, ratings_by_player: @ratings_by_player,
          unplayed_by_player: RecommenderGuideSampleData::UNPLAYED_BY_PLAYER,
          min_comparisons: context.min_comparisons, entries:,
          scoring_weights: @scoring_weights, reference_date: @reference_date
        )
      end

      def build_entries(ranked_games:, rules:, context:)
        ranked_games.map { |ranked| SandboxEntry.new(ranked:, breakdown: build_breakdown(ranked:, rules:, context:)) }
      end

      def build_breakdown(ranked:, rules:, context:)
        values = rules.map do |rule|
          round_component(rule.weight * rule.score_for(boardgame_id: ranked.boardgame.id, context:))
        end
        ScoreBreakdown.new(
          preference: values[0], vote_boost: values[1], unplayed: values[2],
          play_recency: values[3], total: ranked.score
        )
      end

      def round_component(value)
        return value.to_i if value == value.to_i

        value.round(2)
      end
    end
  end
end
