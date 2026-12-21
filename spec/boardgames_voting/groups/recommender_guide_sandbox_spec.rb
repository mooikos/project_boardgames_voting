# frozen_string_literal: true

require_relative "../../../lib/boardgames_voting/groups/recommender_guide_sandbox"

RSpec.describe BoardgamesVoting::Groups::RecommenderGuideSandbox do
  let(:reference_date) { Date.new(2026, 12, 21) }

  describe ".evaluate" do
    it "ranks all 6 sample games with default weights and matching per-rule breakdowns" do
      result = described_class.evaluate(reference_date:)

      expect(result.players.size).to eq(4)
      expect(result.games.size).to eq(6)
      expect(result.min_comparisons).to eq(2)
      expect(result.entries.map { |entry| entry.ranked.boardgame.name }).to eq(
        ["Harbor Traders", "Meadows & Mills", "Lantern Market", "Clockwork Guild", "Starlight Express", "Timberline"]
      )
      expect(result.entries.first.breakdown).to eq(
        BoardgamesVoting::Groups::ScoreBreakdown.new(
          preference: 5.77, vote_boost: 0, unplayed: 0, play_recency: 0, total: 5.77
        )
      )
    end

    it "lets recently played crowd favorites rise when play rotation is turned off" do
      weights = BoardgamesVoting::Groups::ScoringWeights.new(play_recency_weight: 0.0)
      result = described_class.evaluate(scoring_weights: weights, reference_date:)

      expect(result.entries.first.ranked.boardgame.name).to eq("Meadows & Mills")
      expect(result.entries.first.breakdown.play_recency).to eq(0)
    end

    it "lets active voters' favorite climb when vote boost is raised" do
      weights = BoardgamesVoting::Groups::ScoringWeights.new(vote_boost_weight: 0.5)
      result = described_class.evaluate(scoring_weights: weights, reference_date:)
      names = result.entries.map { |entry| entry.ranked.boardgame.name }

      expect(names.index("Clockwork Guild")).to be < names.index("Lantern Market")
    end

    it "shifts unplayed games up or down based on unplayed weight" do
      boosted = described_class.evaluate(
        scoring_weights: BoardgamesVoting::Groups::ScoringWeights.new(unplayed_weight: 1.0),
        reference_date:
      )
      penalized = described_class.evaluate(
        scoring_weights: BoardgamesVoting::Groups::ScoringWeights.new(unplayed_weight: -1.0),
        reference_date:
      )

      expect(boosted.entries.first.ranked.boardgame.name).to eq("Starlight Express")
      expect(penalized.entries.last.ranked.boardgame.name).to eq("Starlight Express")
    end

    it "recomputes min_comparisons and play recency strictly for selected participants" do
      without_dave = described_class.evaluate(participant_ids: [1, 2, 3], reference_date:)
      carol_and_dave = described_class.evaluate(participant_ids: [3, 4], reference_date:)
      meadows = carol_and_dave.entries.find { |entry| entry.ranked.boardgame.name == "Meadows & Mills" }

      expect(without_dave.min_comparisons).to eq(4)
      expect(meadows.ranked.last_played_on).to be_nil
      expect(meadows.breakdown.play_recency).to eq(0)
    end

    it "returns no entries when no participants are selected" do
      result = described_class.evaluate(participant_ids: [], reference_date:)

      expect(result.entries).to be_empty
      expect(result.min_comparisons).to eq(0)
    end
  end
end
