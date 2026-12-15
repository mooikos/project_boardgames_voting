# frozen_string_literal: true

require_relative "../../../lib/boardgames_voting/group_invitations/events_repository"
require_relative "../../../lib/boardgames_voting/groups/repository"

RSpec.describe BoardgamesVoting::GroupInvitations::EventsRepository do
  subject(:repository) { described_class.new(TEST_DB) }

  let(:users_repo) { BoardgamesVoting::Users::Repository.new(TEST_DB) }
  let(:groups_repo) { BoardgamesVoting::Groups::Repository.new(TEST_DB) }
  let(:alice) { users_repo.create(email: "alice@example.test", password_digest: "hash", display_name: "Alice") }
  let(:bob) { users_repo.create(email: "bob@example.test", password_digest: "hash", display_name: "Bob") }
  let(:group) { groups_repo.create(name: "Friday Night", creator_id: alice.id) }

  describe "#record and #for_group" do
    it "records invitation actions and returns them newest-first scoped to the group" do
      other_group = groups_repo.create(name: "Sunday Crew", creator_id: alice.id)
      t1 = Time.utc(2026, 12, 1, 10, 0, 0)
      t2 = Time.utc(2026, 12, 1, 11, 0, 0)

      repository.record(group_id: group.id, actor_id: alice.id, invitee_id: bob.id, action: "invited", occurred_at: t1)
      repository.record(group_id: group.id, actor_id: bob.id, invitee_id: bob.id, action: "accepted", occurred_at: t2)
      repository.record(group_id: other_group.id, actor_id: alice.id, invitee_id: bob.id, action: "invited")

      history = repository.for_group(group.id)
      expect(history.map(&:action)).to eq(%w[accepted invited])
      expect(history.first).to have_attributes(actor_name: "Bob", invitee_name: "Bob")
      expect(history.last).to have_attributes(actor_name: "Alice", invitee_name: "Bob")
      expect(repository.for_group(group.id, limit: 1).size).to eq(1)
    end

    it "raises ArgumentError for unknown actions" do
      expect do
        repository.record(group_id: group.id, actor_id: alice.id, invitee_id: bob.id, action: "deleted")
      end.to raise_error(ArgumentError, /Unknown invitation action/)
    end
  end
end
