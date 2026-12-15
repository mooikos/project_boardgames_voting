# frozen_string_literal: true

require_relative "../../../lib/boardgames_voting/boardgames/boardgame"
require_relative "../../../lib/boardgames_voting/groups/ranker"
require_relative "../../../lib/pairwise_voting"

RSpec.describe BoardgamesVoting::Groups::Ranker do
  subject(:ranker) { described_class.new }

  let(:wingspan) { build_game(1, 266_192, "Wingspan") }
  let(:azul) { build_game(2, 230_802, "Azul") }
  let(:catan) { build_game(3, 13, "Catan") }

  def build_game(id, bgg_id, name)
    BoardgamesVoting::Boardgames::Boardgame.new(id:, bgg_id:, name:, thumbnail_url: nil, image_url: nil)
  end

  def build_rating(item_id, score:, comparisons:)
    PairwiseVoting::Rating.new(item_id:, score:, comparisons:)
  end

  def build_profile(user_id:, ratings: {}, unplayed: [])
    BoardgamesVoting::Groups::MemberProfile.new(
      user_id:,
      ratings_by_game_id: ratings,
      unplayed_game_ids: unplayed.to_set
    )
  end

  describe "#rank" do
    let(:alice_profile) do
      build_profile(
        user_id: 1,
        ratings: {
          wingspan.id => build_rating(wingspan.id, score: 2, comparisons: 2),
          azul.id => build_rating(azul.id, score: 1, comparisons: 2)
        }
      )
    end
    let(:bob_profile) do
      build_profile(
        user_id: 2,
        ratings: { azul.id => build_rating(azul.id, score: 3, comparisons: 3) },
        unplayed: [wingspan.id]
      )
    end

    it "sums member scores, keeps games marked unplayed by some members, and hides uncompared games" do
      ranked = ranker.rank(boardgames: [wingspan, azul, catan], member_profiles: [alice_profile, bob_profile])

      expected = [
        BoardgamesVoting::Groups::RankedBoardgame.new(
          boardgame: azul, score: 4, compared_members_count: 2, unplayed_members_count: 0, total_members_count: 2
        ),
        BoardgamesVoting::Groups::RankedBoardgame.new(
          boardgame: wingspan, score: 2, compared_members_count: 1, unplayed_members_count: 1, total_members_count: 2
        )
      ]

      expect(ranked).to eq(expected)
    end

    it "supports combining multiple custom weighted scoring rules" do
      penalty_rule = Struct.new(:weight) do
        def score_for(boardgame_id:, member_profiles:)
          member_profiles.count { |profile| profile.unplayed_game_ids.include?(boardgame_id) }
        end
      end
      weighted_ranker = described_class.new(
        rules: [BoardgamesVoting::Groups::PreferenceSumRule.new(weight: 1), penalty_rule.new(-0.5)]
      )
      alice = build_profile(user_id: 1, ratings: { wingspan.id => build_rating(wingspan.id, score: 2, comparisons: 2) })
      bob = build_profile(user_id: 2, unplayed: [wingspan.id])

      ranked = weighted_ranker.rank(boardgames: [wingspan], member_profiles: [alice, bob])

      expect(ranked.first.score).to eq(1.5)
    end
  end
end
