# frozen_string_literal: true

require_relative "../../lib/pairwise_voting"

RSpec.describe PairwiseVoting::Engine do
  subject(:engine) { described_class.new(item_ids:, votes:, excluded_item_ids:) }

  let(:item_ids) { %w[item_a item_b] }
  let(:votes) { [] }
  let(:excluded_item_ids) { [] }

  describe "#next_matchup" do
    it "returns an uncompared Matchup from the pool" do
      matchup = engine.next_matchup

      expect(matchup).to be_a(PairwiseVoting::Matchup)
      expect([matchup.left_id, matchup.right_id]).to contain_exactly("item_a", "item_b")
    end

    context "when all pairs have been voted on" do
      let(:matchup) { PairwiseVoting::Matchup.new(left_id: "item_a", right_id: "item_b") }
      let(:votes) { [PairwiseVoting::Vote.new(matchup:, outcome: :left)] }

      it "returns nil" do
        expect(engine.next_matchup).to be_nil
      end
    end

    context "when items are excluded" do
      let(:item_ids) { %w[item_a item_b item_c] }
      let(:excluded_item_ids) { %w[item_b] }

      it "skips matchups containing excluded items" do
        matchup = engine.next_matchup

        expect([matchup.left_id, matchup.right_id]).to contain_exactly("item_a", "item_c")
      end
    end
  end

  describe "#vote" do
    let(:matchup) { PairwiseVoting::Matchup.new(left_id: "item_a", right_id: "item_b") }

    it "records a Vote when outcome is :left" do
      vote = engine.vote(matchup:, outcome: :left)

      expect(vote).to eq(PairwiseVoting::Vote.new(matchup:, outcome: :left))
      expect(votes).to eq([vote])
    end

    it "records a Vote when outcome is :right" do
      vote = engine.vote(matchup:, outcome: :right)

      expect(vote).to eq(PairwiseVoting::Vote.new(matchup:, outcome: :right))
      expect(votes).to eq([vote])
    end

    it "records a Vote when outcome is :skip and marks the pair compared" do
      vote = engine.vote(matchup:, outcome: :skip)

      expect(vote).to eq(PairwiseVoting::Vote.new(matchup:, outcome: :skip))
      expect(engine.next_matchup).to be_nil
    end

    it "raises UnknownOutcomeError for string outcomes" do
      expect { engine.vote(matchup:, outcome: "right") }
        .to raise_error(PairwiseVoting::UnknownOutcomeError)
    end

    it "raises UnknownOutcomeError for unsupported outcomes" do
      expect { engine.vote(matchup:, outcome: :up) }
        .to raise_error(PairwiseVoting::UnknownOutcomeError)
    end

    it "raises DuplicateVoteError when voting on the same pair twice" do
      engine.vote(matchup:, outcome: :left)
      reversed = PairwiseVoting::Matchup.new(left_id: "item_b", right_id: "item_a")

      expect { engine.vote(matchup: reversed, outcome: :right) }
        .to raise_error(PairwiseVoting::DuplicateVoteError)
    end
  end

  describe "#rankings" do
    let(:item_ids) { %w[item_a item_b item_c] }
    let(:votes) do
      [
        PairwiseVoting::Vote.new(
          matchup: PairwiseVoting::Matchup.new(left_id: "item_a", right_id: "item_b"),
          outcome: :left
        ),
        PairwiseVoting::Vote.new(
          matchup: PairwiseVoting::Matchup.new(left_id: "item_c", right_id: "item_a"),
          outcome: :right
        ),
        PairwiseVoting::Vote.new(
          matchup: PairwiseVoting::Matchup.new(left_id: "item_b", right_id: "item_c"),
          outcome: :skip
        )
      ]
    end

    it "orders items by descending score with comparison counts while ignoring skips" do
      expected_rankings = [
        PairwiseVoting::Rating.new(item_id: "item_a", score: 2, comparisons: 2),
        PairwiseVoting::Rating.new(item_id: "item_b", score: -1, comparisons: 1),
        PairwiseVoting::Rating.new(item_id: "item_c", score: -1, comparisons: 1)
      ]

      expect(engine.rankings).to eq(expected_rankings)
    end

    context "when items are excluded" do
      let(:excluded_item_ids) { %w[item_b] }

      it "omits excluded items and ignores votes involving them" do
        expected_rankings = [
          PairwiseVoting::Rating.new(item_id: "item_a", score: 1, comparisons: 1),
          PairwiseVoting::Rating.new(item_id: "item_c", score: -1, comparisons: 1)
        ]

        expect(engine.rankings).to eq(expected_rankings)
        expect(engine.excluded_item_ids).to eq(Set["item_b"])
      end
    end

    context "when a recorded vote has an unknown outcome" do
      let(:votes) do
        [
          PairwiseVoting::Vote.new(
            matchup: PairwiseVoting::Matchup.new(left_id: "item_a", right_id: "item_b"),
            outcome: :invalid
          )
        ]
      end

      it "raises UnknownOutcomeError" do
        expect { engine.rankings }.to raise_error(PairwiseVoting::UnknownOutcomeError)
      end
    end
  end
end
