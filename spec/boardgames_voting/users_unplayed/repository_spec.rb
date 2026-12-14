# frozen_string_literal: true

require_relative "../../../lib/boardgames_voting/users_unplayed/repository"

RSpec.describe BoardgamesVoting::UsersUnplayed::Repository do
  subject(:repository) { described_class.new(TEST_DB) }

  let(:users_repo) { BoardgamesVoting::Users::Repository.new(TEST_DB) }
  let(:games_repo) { BoardgamesVoting::Boardgames::Repository.new(TEST_DB) }
  let(:alice) { users_repo.create(email: "alice@example.test", password_digest: "hash", display_name: "Alice") }
  let(:wingspan) { games_repo.create(bgg_id: 266_192, name: "Wingspan") }
  let(:azul) { games_repo.create(bgg_id: 230_802, name: "Azul") }

  describe "#mark and #boardgame_ids_for_user" do
    it "records unplayed boardgame IDs for a user and ignores duplicate marks" do
      repository.mark(user_id: alice.id, boardgame_id: wingspan.id)
      repository.mark(user_id: alice.id, boardgame_id: wingspan.id)

      expect(repository.boardgame_ids_for_user(alice.id)).to eq(Set[wingspan.id])
    end

    it "isolates each user's unplayed boardgames from other users" do
      bob = users_repo.create(email: "bob@example.test", password_digest: "hash", display_name: "Bob")

      repository.mark(user_id: alice.id, boardgame_id: wingspan.id)
      repository.mark(user_id: bob.id, boardgame_id: azul.id)

      expect(repository.boardgame_ids_for_user(alice.id)).to eq(Set[wingspan.id])
      expect(repository.boardgame_ids_for_user(bob.id)).to eq(Set[azul.id])
    end

    it "returns an empty Set when the user has not marked any games unplayed" do
      expect(repository.boardgame_ids_for_user(alice.id)).to eq(Set.new)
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
