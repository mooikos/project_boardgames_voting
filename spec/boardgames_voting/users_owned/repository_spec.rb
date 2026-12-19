# frozen_string_literal: true

require_relative "../../../lib/boardgames_voting/users_owned/repository"

RSpec.describe BoardgamesVoting::UsersOwned::Repository do
  subject(:repository) { described_class.new(TEST_DB) }

  let(:users_repo) { BoardgamesVoting::Users::Repository.new(TEST_DB) }
  let(:games_repo) { BoardgamesVoting::Boardgames::Repository.new(TEST_DB) }
  let(:alice) { users_repo.create(email: "alice@example.test", password_digest: "hash", display_name: "Alice") }
  let(:wingspan) { games_repo.create(bgg_id: 266_192, name: "Wingspan") }
  let(:azul) { games_repo.create(bgg_id: 230_802, name: "Azul") }

  def create_bob
    users_repo.create(email: "bob@example.test", password_digest: "hash", display_name: "Bob")
  end

  describe "#mark and #boardgame_ids_for_user" do
    it "records owned boardgame IDs for a user and ignores duplicate marks" do
      repository.mark(user_id: alice.id, boardgame_id: wingspan.id)
      repository.mark(user_id: alice.id, boardgame_id: wingspan.id)

      expect(repository.boardgame_ids_for_user(alice.id)).to eq(Set[wingspan.id])
    end

    it "isolates each user's owned boardgames from other users" do
      bob = create_bob

      repository.mark(user_id: alice.id, boardgame_id: wingspan.id)
      repository.mark(user_id: bob.id, boardgame_id: azul.id)

      expect(repository.boardgame_ids_for_user(alice.id)).to eq(Set[wingspan.id])
      expect(repository.boardgame_ids_for_user(bob.id)).to eq(Set[azul.id])
    end

    it "returns an empty Set when the user has not marked any games owned" do
      expect(repository.boardgame_ids_for_user(alice.id)).to eq(Set.new)
    end
  end

  describe "#boardgame_ids_for_users" do
    it "returns the union of boardgame IDs owned by any of the given users" do
      bob = create_bob

      repository.mark(user_id: alice.id, boardgame_id: wingspan.id)
      repository.mark(user_id: bob.id, boardgame_id: azul.id)
      repository.mark(user_id: bob.id, boardgame_id: wingspan.id)

      expect(repository.boardgame_ids_for_users([alice.id, bob.id])).to eq(Set[wingspan.id, azul.id])
      expect(repository.boardgame_ids_for_users([])).to eq(Set.new)
    end
  end

  describe "#update_expanded_max_players, #expanded_max_players_for_user, and #max_expanded_players_for_users" do
    it "stores and clears per-owner overrides and returns the highest max across multiple users" do
      bob = create_bob
      repository.mark(user_id: alice.id, boardgame_id: wingspan.id)
      repository.mark(user_id: bob.id, boardgame_id: wingspan.id)

      expect(repository.update_expanded_max_players(user_id: alice.id, boardgame_id: wingspan.id,
                                                    expanded_max_players: 7)).to eq(1)
      expect(repository.update_expanded_max_players(user_id: bob.id, boardgame_id: wingspan.id,
                                                    expanded_max_players: 8)).to eq(1)
      expect(repository.expanded_max_players_for_user(alice.id)).to eq(wingspan.id => 7)
      expect(repository.max_expanded_players_for_users([alice.id, bob.id])).to eq(wingspan.id => 8)

      repository.update_expanded_max_players(user_id: bob.id, boardgame_id: wingspan.id, expanded_max_players: nil)
      expect(repository.max_expanded_players_for_users([alice.id, bob.id])).to eq(wingspan.id => 7)
    end
  end

  describe "#unmark" do
    it "removes only the specified user and boardgame pair" do
      repository.mark(user_id: alice.id, boardgame_id: wingspan.id)
      repository.mark(user_id: alice.id, boardgame_id: azul.id)

      repository.unmark(user_id: alice.id, boardgame_id: wingspan.id)

      expect(repository.boardgame_ids_for_user(alice.id)).to eq(Set[azul.id])
    end
  end
end
