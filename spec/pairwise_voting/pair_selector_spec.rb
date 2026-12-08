# frozen_string_literal: true

require_relative "../../lib/pairwise_voting"

RSpec.describe PairwiseVoting::PairSelector do
  subject(:pair_selector) { described_class.new(item_ids: item_ids, votes: votes) }

  let(:item_a) { "item_a" }
  let(:item_b) { "item_b" }
  let(:item_ids) { [item_a, item_b] }
  let(:votes) { [] }

  describe ".new" do
    it "raises InsufficientItemsError when fewer than 2 unique items are given" do
      expect { described_class.new(item_ids: [item_a, item_a]) }
        .to raise_error(PairwiseVoting::InsufficientItemsError)
    end
  end

  describe "#select" do
    it "returns a Matchup of two distinct items" do
      matchup = pair_selector.select

      expect(matchup).to be_a(PairwiseVoting::Matchup)
      expect([matchup.left_id, matchup.right_id]).to contain_exactly(item_a, item_b)
    end

    context "when a pair has already been compared" do
      let(:item_c) { "item_c" }
      let(:item_ids) { [item_a, item_b, item_c] }
      let(:votes) { [{ winner_id: item_b, loser_id: item_a }] }

      it "skips the compared pair regardless of winner/loser order" do
        matchup = pair_selector.select

        expect([matchup.left_id, matchup.right_id]).to include(item_c)
      end
    end

    context "when all pairs have been compared" do
      let(:votes) { [{ winner_id: item_a, loser_id: item_b }] }

      it "returns nil" do
        expect(pair_selector.select).to be_nil
      end
    end
  end
end
