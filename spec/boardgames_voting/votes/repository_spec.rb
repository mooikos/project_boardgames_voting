# frozen_string_literal: true

require_relative "../../../lib/boardgames_voting/votes/repository"

RSpec.describe BoardgamesVoting::Votes::Repository do
  subject(:repository) { described_class.new(TEST_DB) }

  let(:users_repo) { BoardgamesVoting::Users::Repository.new(TEST_DB) }
  let(:games_repo) { BoardgamesVoting::Boardgames::Repository.new(TEST_DB) }
  let(:alice) { users_repo.create(email: "alice@example.test", password_digest: "hash", display_name: "Alice") }
  let(:wingspan) { games_repo.create(bgg_id: 266_192, name: "Wingspan") }
  let(:azul) { games_repo.create(bgg_id: 230_802, name: "Azul") }

  def build_vote(left, right, outcome:)
    matchup = PairwiseVoting::Matchup.new(left_id: left.id, right_id: right.id)
    PairwiseVoting::Vote.new(matchup:, outcome:)
  end

  describe "#record and #for_voter" do
    it "persists votes and returns all recorded votes for that voter" do
      brass = games_repo.create(bgg_id: 224_517, name: "Brass: Birmingham")
      first_vote = build_vote(wingspan, azul, outcome: :left)
      second_vote = build_vote(azul, brass, outcome: :right)

      expect(repository.record(voter_id: alice.id, vote: first_vote)).to eq(first_vote)
      repository.record(voter_id: alice.id, vote: second_vote)

      expect(repository.for_voter(alice.id)).to contain_exactly(first_vote, second_vote)
    end

    it "isolates each voter's comparisons from other users" do
      bob = users_repo.create(email: "bob@example.test", password_digest: "hash", display_name: "Bob")
      alice_vote = build_vote(wingspan, azul, outcome: :left)
      bob_vote = build_vote(wingspan, azul, outcome: :right)

      repository.record(voter_id: alice.id, vote: alice_vote)
      repository.record(voter_id: bob.id, vote: bob_vote)

      expect(repository.for_voter(alice.id)).to eq([alice_vote])
      expect(repository.for_voter(bob.id)).to eq([bob_vote])
    end

    it "returns an empty array when the voter has not recorded any votes" do
      expect(repository.for_voter(alice.id)).to eq([])
    end
  end
end
