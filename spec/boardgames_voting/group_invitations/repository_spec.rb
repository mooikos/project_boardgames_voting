# frozen_string_literal: true

require_relative "../../../lib/boardgames_voting/group_invitations/repository"
require_relative "../../../lib/boardgames_voting/groups/repository"

RSpec.describe BoardgamesVoting::GroupInvitations::Repository do
  subject(:repository) { described_class.new(TEST_DB) }

  let(:users_repo) { BoardgamesVoting::Users::Repository.new(TEST_DB) }
  let(:groups_repo) { BoardgamesVoting::Groups::Repository.new(TEST_DB) }
  let(:alice) { users_repo.create(email: "alice@example.test", password_digest: "hash", display_name: "Alice") }
  let(:bob) { users_repo.create(email: "bob@example.test", password_digest: "hash", display_name: "Bob") }
  let(:group) { groups_repo.create(name: "Friday Night", creator_id: alice.id) }

  describe "#invite, #for_group, #for_invitee, #count_for_invitee, and #invited_user_ids_for_group" do
    it "creates an invitation idempotently and exposes group and invitee views" do
      first_id = repository.invite(group_id: group.id, inviter_id: alice.id, invitee_id: bob.id)
      second_id = repository.invite(group_id: group.id, inviter_id: alice.id, invitee_id: bob.id)

      expect(second_id).to eq(first_id)
      expect(repository.count_for_invitee(bob.id)).to eq(1)
      expect(repository.invited_user_ids_for_group(group.id)).to eq(Set[bob.id])

      outgoing = repository.for_group(group.id)
      incoming = repository.for_invitee(bob.id)
      expect(outgoing).to eq(incoming)
      expect(incoming.first).to have_attributes(
        id: first_id,
        group_id: group.id,
        group_name: "Friday Night",
        inviter_name: "Alice",
        invitee_name: "Bob"
      )
    end
  end

  describe "#accept" do
    it "atomically adds the invitee as a group member and removes the invitation" do
      repository.invite(group_id: group.id, inviter_id: alice.id, invitee_id: bob.id)

      expect(repository.accept(group_id: group.id, invitee_id: bob.id)).to be(true)
      expect(groups_repo.member?(group_id: group.id, user_id: bob.id)).to be(true)
      expect(repository.count_for_invitee(bob.id)).to eq(0)
      expect(repository.events_for_group(group.id).map(&:action)).to eq(%w[accepted invited])
    end

    it "returns false without adding membership when no pending invitation exists" do
      expect(repository.accept(group_id: group.id, invitee_id: bob.id)).to be(false)
      expect(groups_repo.member?(group_id: group.id, user_id: bob.id)).to be(false)
    end
  end

  describe "#delete_for_group and #delete_for_invitee" do
    it "scopes deletion to the matching group or invitee and logs canceled/declined events" do
      other_group = groups_repo.create(name: "Sunday Crew", creator_id: alice.id)
      invite_id = repository.invite(group_id: group.id, inviter_id: alice.id, invitee_id: bob.id)

      expect(repository.delete_for_group(id: invite_id, group_id: other_group.id, actor_id: alice.id)).to eq(0)
      expect(repository.delete_for_invitee(id: invite_id, invitee_id: alice.id)).to eq(0)
      expect(repository.delete_for_group(id: invite_id, group_id: group.id, actor_id: alice.id)).to eq(1)

      second_id = repository.invite(group_id: group.id, inviter_id: alice.id, invitee_id: bob.id)
      expect(repository.delete_for_invitee(id: second_id, invitee_id: bob.id)).to eq(1)
      expect(repository.events_for_group(group.id).map(&:action)).to eq(%w[declined invited canceled invited])
    end
  end
end
