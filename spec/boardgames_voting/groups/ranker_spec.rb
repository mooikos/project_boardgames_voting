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

  def build_profile(user_id:, ratings: {}, unplayed: [], total_comparisons: nil)
    BoardgamesVoting::Groups::MemberProfile.new(
      user_id:,
      ratings_by_game_id: ratings,
      unplayed_game_ids: unplayed.to_set,
      total_comparisons:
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

    it "normalizes member scores, keeps games marked unplayed by some members, and hides uncompared games" do
      ranked = ranker.rank(boardgames: [wingspan, azul, catan], member_profiles: [alice_profile, bob_profile])

      expected = [
        BoardgamesVoting::Groups::RankedBoardgame.new(
          boardgame: azul, score: 3, compared_members_count: 2, unplayed_members_count: 0, total_members_count: 2
        ),
        BoardgamesVoting::Groups::RankedBoardgame.new(
          boardgame: wingspan, score: 2, compared_members_count: 1, unplayed_members_count: 1, total_members_count: 2
        )
      ]

      expect(ranked).to eq(expected)
    end

    it "uses a single ranking-wide minimum comparison baseline so lighter voters do not penalize games" do
      heavy = build_profile(
        user_id: 1,
        ratings: { wingspan.id => build_rating(wingspan.id, score: 8, comparisons: 9),
                   azul.id => build_rating(azul.id, score: 8, comparisons: 9) }
      )
      medium = build_profile(
        user_id: 2,
        ratings: { wingspan.id => build_rating(wingspan.id, score: 3, comparisons: 6),
                   azul.id => build_rating(azul.id, score: 3, comparisons: 6) }
      )
      light = build_profile(user_id: 3, ratings: { wingspan.id => build_rating(wingspan.id, score: 2, comparisons: 2) })

      ranked = ranker.rank(boardgames: [wingspan, azul], member_profiles: [heavy, medium, light])

      expect(ranked.map { |entry| [entry.boardgame.name, entry.score] }).to eq([["Wingspan", 4.78], ["Azul", 2.78]])
    end

    it "supports combining multiple custom weighted scoring rules" do
      penalty_rule = Struct.new(:weight) do
        def score_for(boardgame_id:, context:)
          context.member_profiles.count { |profile| profile.unplayed_game_ids.include?(boardgame_id) }
        end
      end
      weighted_ranker = described_class.new(
        rules: [BoardgamesVoting::Groups::NormalizedPreferenceSumRule.new(weight: 1), penalty_rule.new(-0.5)]
      )
      alice = build_profile(user_id: 1, ratings: { wingspan.id => build_rating(wingspan.id, score: 2, comparisons: 2) })
      bob = build_profile(user_id: 2, unplayed: [wingspan.id])

      ranked = weighted_ranker.rank(boardgames: [wingspan], member_profiles: [alice, bob])

      expect(ranked.first.score).to eq(1.5)
    end

    it "applies UnplayedMembersRule bidirectionally for negative penalty and positive discovery boost" do
      penalized = described_class.new(
        rules: BoardgamesVoting::Groups::ScoringWeights.new(unplayed_weight: -0.5).build_rules
      )
      boosted = described_class.new(
        rules: BoardgamesVoting::Groups::ScoringWeights.new(unplayed_weight: 0.5).build_rules
      )

      penalized_ranked = penalized.rank(boardgames: [wingspan, azul], member_profiles: [alice_profile, bob_profile])
      boosted_ranked = boosted.rank(boardgames: [wingspan, azul], member_profiles: [alice_profile, bob_profile])

      expect(penalized_ranked.map { |entry| [entry.boardgame.name, entry.score] }).to eq([["Azul", 3], ["Wingspan", 1]])
      expect(boosted_ranked.map { |entry| [entry.boardgame.name, entry.score] })
        .to eq([["Azul", 3], ["Wingspan", 3]])
    end

    it "boosts participants with more total comparisons smoothly when VoteActivityBoostRule is enabled" do
      active = build_profile(
        user_id: 1,
        ratings: { azul.id => build_rating(azul.id, score: 2, comparisons: 2) },
        total_comparisons: 9
      )
      newcomer = build_profile(
        user_id: 2,
        ratings: { catan.id => build_rating(catan.id, score: 2, comparisons: 2) },
        total_comparisons: 1
      )
      boosted = described_class.new(
        rules: BoardgamesVoting::Groups::ScoringWeights.new(vote_boost_weight: 0.5).build_rules
      )

      ranked = boosted.rank(boardgames: [azul, catan], member_profiles: [active, newcomer])

      expect(ranked.map { |entry| [entry.boardgame.name, entry.score] }).to eq([["Azul", 3], ["Catan", 2.3]])
    end

    it "applies PlayRecencyRule cooldown to recently played games while leaving unlogged games unchanged" do
      today = Date.new(2026, 12, 19)
      last_played = { azul.id => today, wingspan.id => today - 14 }
      args = { boardgames: [wingspan, azul], member_profiles: [alice_profile, bob_profile],
               last_played_by_game_id: last_played, reference_date: today }
      ranked = ranker.rank(**args)
      no_cooldown_rules = BoardgamesVoting::Groups::ScoringWeights.new(play_recency_weight: 0.0).build_rules
      unpenalized = described_class.new(rules: no_cooldown_rules).rank(**args)

      expect(ranked.map { |entry| [entry.boardgame.name, entry.score, entry.last_played_on] })
        .to eq([["Azul", 2, today], ["Wingspan", 1.5, today - 14]])
      expect(unpenalized.map { |entry| [entry.boardgame.name, entry.score] }).to eq([["Azul", 3], ["Wingspan", 2]])
    end

    it "parses, clamps, and defaults ScoringWeights safely from query params" do
      defaults = BoardgamesVoting::Groups::ScoringWeights.from_params({})
      custom = BoardgamesVoting::Groups::ScoringWeights.from_params(
        preference_weight: "5.0", unplayed_weight: "-3.5", vote_boost_weight: "4.0", play_recency_weight: "0"
      )
      invalid = BoardgamesVoting::Groups::ScoringWeights.from_params(
        preference_weight: "abc", unplayed_weight: "", vote_boost_weight: "bad", play_recency_weight: "nope"
      )

      expect(defaults).to be_default
      expect(custom).to have_attributes(
        preference_weight: 2.0, unplayed_weight: -2.0, vote_boost_weight: 2.0, play_recency_weight: 0.0
      )
      expect(custom).not_to be_default
      expect(invalid).to eq(defaults)
    end
  end
end
