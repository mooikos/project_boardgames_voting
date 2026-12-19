# frozen_string_literal: true

require_relative "../../../lib/boardgames_voting/boardgames/repository"
require_relative "../../../lib/boardgames_voting/group_plays/repository"
require_relative "../../../lib/boardgames_voting/groups/repository"
require_relative "../../../lib/boardgames_voting/users/repository"
require_relative "../../../lib/boardgames_voting/users_unplayed/repository"

RSpec.describe BoardgamesVoting::GroupPlays::Repository do
  subject(:repository) { described_class.new(TEST_DB) }

  let(:users_repo) { BoardgamesVoting::Users::Repository.new(TEST_DB) }
  let(:boardgames_repo) { BoardgamesVoting::Boardgames::Repository.new(TEST_DB) }
  let(:groups_repo) { BoardgamesVoting::Groups::Repository.new(TEST_DB) }
  let(:unplayed_repo) { BoardgamesVoting::UsersUnplayed::Repository.new(TEST_DB) }

  def build_user(name)
    users_repo.create(email: "#{name.downcase}@example.test", password_digest: "hash", display_name: name)
  end

  def build_play(group:, boardgame:, played_on:, participant_ids:, notes: nil)
    BoardgamesVoting::GroupPlays::NewPlay.new(
      group_id: group.id,
      boardgame_id: boardgame.id,
      played_on:,
      participant_ids:,
      recorded_by_user_id: participant_ids.first,
      notes:
    )
  end

  def record_play(group:, boardgame:, played_on:, participant_ids:, notes: nil)
    repository.record(build_play(group:, boardgame:, played_on:, participant_ids:, notes:))
  end

  describe "#record" do
    it "records the play and participants and clears unplayed marks only for participants" do
      alice, bob, carol = %w[Alice Bob Carol].map { |name| build_user(name) }
      group = groups_repo.create(name: "Friday Night", creator_id: alice.id)
      wingspan = boardgames_repo.create(bgg_id: 266_192, name: "Wingspan")
      unplayed_repo.mark(user_id: bob.id, boardgame_id: wingspan.id)
      unplayed_repo.mark(user_id: carol.id, boardgame_id: wingspan.id)

      record_play(group:, boardgame: wingspan, played_on: "2026-12-10",
                  participant_ids: [bob.id, alice.id], notes: "  Great finish!  ")

      expect(repository.list_for_group(group.id).first).to have_attributes(
        boardgame_name: "Wingspan", played_on: Date.new(2026, 12, 10),
        participant_names: %w[Alice Bob], notes: "Great finish!"
      )
      expect(unplayed_repo.boardgame_ids_for_user(bob.id)).to be_empty
      expect(unplayed_repo.boardgame_ids_for_user(carol.id)).to include(wingspan.id)
    end

    it "validates participants, date format, and maximum note length" do
      alice = build_user("Alice")
      group = groups_repo.create(name: "Friday Night", creator_id: alice.id)
      wingspan = boardgames_repo.create(bgg_id: 266_192, name: "Wingspan")

      expect { build_play(group:, boardgame: wingspan, played_on: "2026-12-10", participant_ids: []) }
        .to raise_error(ArgumentError, "Select at least one participant.")
      expect { build_play(group:, boardgame: wingspan, played_on: "not-a-date", participant_ids: [alice.id]) }
        .to raise_error(ArgumentError, "Please enter a valid play date.")
      expect do
        build_play(group:, boardgame: wingspan, played_on: "2026-12-10",
                   participant_ids: [alice.id], notes: "a" * 501)
      end.to raise_error(ArgumentError, /at most 500 characters/)
    end
  end

  describe "#list_for_group, #count_for_group, and #delete_for_group" do
    it "orders plays newest-first with pagination and scopes deletion to the group" do
      alice = build_user("Alice")
      group = groups_repo.create(name: "Friday Night", creator_id: alice.id)
      other_group = groups_repo.create(name: "Sunday Crew", creator_id: alice.id)
      wingspan = boardgames_repo.create(bgg_id: 266_192, name: "Wingspan")
      azul = boardgames_repo.create(bgg_id: 230_802, name: "Azul")

      older_id = record_play(group:, boardgame: wingspan, played_on: "2026-12-01", participant_ids: [alice.id])
      record_play(group:, boardgame: azul, played_on: "2026-12-15", participant_ids: [alice.id])

      expect(repository.count_for_group(group.id)).to eq(2)
      expect(repository.list_for_group(group.id, limit: 1, offset: 0).map(&:boardgame_name)).to eq(["Azul"])
      expect(repository.delete_for_group(id: older_id, group_id: other_group.id)).to eq(0)
      expect(repository.delete_for_group(id: older_id, group_id: group.id)).to eq(1)
      expect(repository.count_for_group(group.id)).to eq(1)
    end
  end

  describe "#last_played_by_boardgame" do
    it "returns the latest play date per game scoped strictly to the given participants" do
      alice, bob = %w[Alice Bob].map { |name| build_user(name) }
      group = groups_repo.create(name: "Friday Night", creator_id: alice.id)
      wingspan = boardgames_repo.create(bgg_id: 266_192, name: "Wingspan")
      azul = boardgames_repo.create(bgg_id: 230_802, name: "Azul")

      record_play(group:, boardgame: wingspan, played_on: "2026-12-01", participant_ids: [alice.id])
      record_play(group:, boardgame: wingspan, played_on: "2026-12-18", participant_ids: [bob.id])
      record_play(group:, boardgame: azul, played_on: "2026-12-12", participant_ids: [alice.id, bob.id])

      expect(repository.last_played_by_boardgame(group_id: group.id, participant_ids: [alice.id]))
        .to eq(wingspan.id => Date.new(2026, 12, 1), azul.id => Date.new(2026, 12, 12))
      expect(repository.last_played_by_boardgame(group_id: group.id, participant_ids: [alice.id, bob.id]))
        .to eq(wingspan.id => Date.new(2026, 12, 18), azul.id => Date.new(2026, 12, 12))
      expect(repository.last_played_by_boardgame(group_id: group.id, participant_ids: [])).to eq({})
    end
  end
end
