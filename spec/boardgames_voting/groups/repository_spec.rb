# frozen_string_literal: true

require_relative "../../../lib/boardgames_voting/groups/repository"

RSpec.describe BoardgamesVoting::Groups::Repository do
  subject(:repository) { described_class.new(TEST_DB) }

  let(:users_repo) { BoardgamesVoting::Users::Repository.new(TEST_DB) }
  let(:alice) { users_repo.create(email: "alice@example.test", password_digest: "hash", display_name: "Alice") }
  let(:bob) { users_repo.create(email: "bob@example.test", password_digest: "hash", display_name: "Bob") }

  describe "#create and #for_user" do
    it "creates a group, adds the creator as a member, and lists groups alphabetically per user" do
      friday = repository.create(name: "  Friday Night  ", creator_id: alice.id)
      casual = repository.create(name: "Casual Crew", creator_id: alice.id)

      expect(friday.name).to eq("Friday Night")
      expect(repository.for_user(alice.id)).to eq([casual, friday])
      expect(repository.for_user(bob.id)).to eq([])
    end

    it "raises ArgumentError when name is blank" do
      expect { repository.create(name: "   ", creator_id: alice.id) }.to raise_error(ArgumentError)
    end
  end

  describe "#find_for_member, #add_member, and #members" do
    it "scopes lookup to members and lists members alphabetically" do
      group = repository.create(name: "Friday Night", creator_id: bob.id)

      expect(repository.find_for_member(group_id: group.id, user_id: alice.id)).to be_nil

      repository.add_member(group_id: group.id, user_id: alice.id)
      repository.add_member(group_id: group.id, user_id: alice.id)

      expect(repository.find_for_member(group_id: group.id, user_id: alice.id)).to eq(group)
      expect(repository.members(group.id)).to eq([alice, bob])
    end
  end

  describe "#remove_member" do
    it "removes a member while keeping the group when others remain" do
      group = repository.create(name: "Friday Night", creator_id: alice.id)
      repository.add_member(group_id: group.id, user_id: bob.id)

      expect(repository.remove_member(group_id: group.id, user_id: bob.id)).to eq(1)
      expect(repository.members(group.id)).to eq([alice])
    end

    it "deletes the group when the last member leaves" do
      group = repository.create(name: "Solo Group", creator_id: alice.id)

      expect(repository.remove_member(group_id: group.id, user_id: alice.id)).to eq(1)
      expect(TEST_DB[:groups].where(id: group.id).first).to be_nil
    end
  end
end
