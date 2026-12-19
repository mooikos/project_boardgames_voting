# frozen_string_literal: true

require_relative "../../lib/pairwise_voting"

RSpec.describe PairwiseVoting::PairSelector do
  subject(:pair_selector) { described_class.new(item_ids:, compared_pairs:, excluded_ids:) }

  let(:item_ids) { %w[item_a item_b] }
  let(:compared_pairs) { [] }
  let(:excluded_ids) { [] }

  describe ".new" do
    it "raises InsufficientItemsError when fewer than 2 unique items are given" do
      expect { described_class.new(item_ids: %w[item_a item_a]) }
        .to raise_error(PairwiseVoting::InsufficientItemsError)
    end
  end

  describe "#select" do
    it "returns a Matchup of two distinct items" do
      matchup = pair_selector.select

      expect(matchup).to be_a(PairwiseVoting::Matchup)
      expect([matchup.left_id, matchup.right_id]).to contain_exactly("item_a", "item_b")
    end

    context "when a pair has already been compared" do
      let(:item_ids) { %w[item_a item_b item_c] }
      let(:compared_pairs) { [%w[item_b item_a]] }

      it "skips the compared pair regardless of item order" do
        matchup = pair_selector.select

        expect([matchup.left_id, matchup.right_id]).to include("item_c")
      end
    end

    context "when all pairs have been compared" do
      let(:compared_pairs) { [%w[item_a item_b]] }

      it "returns nil" do
        expect(pair_selector.select).to be_nil
      end
    end

    context "when some items have fewer comparisons than others" do
      let(:item_ids) { %w[item_a item_b item_c item_d] }
      let(:compared_pairs) { [%w[item_a item_b]] }

      it "prioritizes pairing the least-compared items first" do
        matchup = pair_selector.select

        expect([matchup.left_id, matchup.right_id]).to contain_exactly("item_c", "item_d")
      end

      it "immediately surfaces a newly added uncompared item" do
        selector = described_class.new(
          item_ids: %w[item_a item_b item_c item_d],
          compared_pairs: [%w[item_a item_b], %w[item_b item_c], %w[item_a item_c]]
        )

        matchup = selector.select
        expect([matchup.left_id, matchup.right_id]).to include("item_d")
      end
    end

    context "when an item is excluded" do
      let(:item_ids) { %w[item_a item_b item_c] }
      let(:excluded_ids) { %w[item_b] }

      it "never selects matchups containing the excluded item" do
        matchup = pair_selector.select

        expect([matchup.left_id, matchup.right_id]).to contain_exactly("item_a", "item_c")
      end

      it "returns nil when fewer than 2 non-excluded items remain" do
        pair_selector.exclude("item_a")

        expect(pair_selector.select).to be_nil
      end

      it "still allows historical compared pairs referencing the excluded item" do
        selector = described_class.new(
          item_ids:,
          compared_pairs: [%w[item_a item_b]],
          excluded_ids: %w[item_b]
        )

        matchup = selector.select
        expect([matchup.left_id, matchup.right_id]).to contain_exactly("item_a", "item_c")
      end
    end

    context "when current scores are provided" do
      it "pairs the least-compared item with its closest-scored uncompared partner" do
        selector = described_class.new(
          item_ids: %w[item_a item_b item_c item_d],
          compared_pairs: [%w[item_a item_c], %w[item_b item_d]]
        )
        scores = { "item_a" => 3, "item_b" => 3, "item_c" => 0, "item_d" => 0 }

        10.times do
          matchup = selector.select(scores:)
          pair = [matchup.left_id, matchup.right_id].sort
          expect(pair).to eq(%w[item_a item_b]).or eq(%w[item_c item_d])
        end
      end

      it "breaks equal score-distance ties by choosing the least-compared partner" do
        selector = described_class.new(
          item_ids: %w[item_a item_b item_c item_d],
          compared_pairs: [%w[item_b item_d], %w[item_c item_d]]
        )
        scores = { "item_a" => 1, "item_b" => 1, "item_c" => 1, "item_d" => 1 }

        10.times do
          matchup = selector.select(scores:)
          expect([matchup.left_id, matchup.right_id]).not_to include("item_d")
          expect([matchup.left_id, matchup.right_id]).to include("item_a")
        end
      end

      it "stops locking onto the single least-compared item once all eligible items meet placement_threshold" do
        selector = described_class.new(
          item_ids: %w[item_a item_b item_c item_d item_e],
          compared_pairs: [
            %w[item_a item_b], %w[item_a item_c],
            %w[item_b item_c], %w[item_b item_d],
            %w[item_c item_d], %w[item_d item_e], %w[item_e item_b]
          ]
        )

        pairs_without_e = 40.times.count do
          matchup = selector.select(placement_threshold: 2)
          ![matchup.left_id, matchup.right_id].include?("item_e")
        end

        expect(pairs_without_e).to be_positive
      end
    end
  end

  describe "#exclude" do
    it "raises InvalidVoteError when the item ID is not in the pool" do
      expect { pair_selector.exclude("unknown_item") }
        .to raise_error(PairwiseVoting::InvalidVoteError)
    end
  end

  describe "#mark_compared" do
    it "raises DuplicateVoteError when the same pair is marked twice in reverse order" do
      pair_selector.mark_compared("item_a", "item_b")

      expect { pair_selector.mark_compared("item_b", "item_a") }
        .to raise_error(PairwiseVoting::DuplicateVoteError)
    end

    it "raises InvalidVoteError when an item ID is not in the pool" do
      expect { pair_selector.mark_compared("item_a", "unknown_item") }
        .to raise_error(PairwiseVoting::InvalidVoteError)
    end

    it "raises InvalidVoteError when both item IDs are identical" do
      expect { pair_selector.mark_compared("item_a", "item_a") }
        .to raise_error(PairwiseVoting::InvalidVoteError)
    end
  end
end
