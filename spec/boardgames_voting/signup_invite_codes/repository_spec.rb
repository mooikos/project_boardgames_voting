# frozen_string_literal: true

require_relative "../../../lib/boardgames_voting/signup_invite_codes/repository"

RSpec.describe BoardgamesVoting::SignupInviteCodes::Repository do
  subject(:repository) { described_class.new(TEST_DB) }

  let(:users_repo) { BoardgamesVoting::Users::Repository.new(TEST_DB) }
  let(:alice) { users_repo.create(email: "alice@example.test", password_digest: "hash", display_name: "Alice") }
  let(:bob) { users_repo.create(email: "bob@example.test", password_digest: "hash", display_name: "Bob") }

  describe "#generate, #available?, #claim?, and #counts" do
    it "stores SHA-256 digests without plaintext codes" do
      codes = repository.generate(count: 2)

      expect(codes.size).to eq(2)
      expect(codes.first).to match(/\A[A-Z0-9]{4}-[A-Z0-9]{4}-[A-Z0-9]{4}\z/)
      expect(TEST_DB[:signup_invite_codes].select_map(:code_digest)).not_to include(codes.first)
      expect(repository.available?("  #{codes.first.downcase}  ")).to be(true)
    end

    it "allows claiming each code at most once and tracks counts" do
      codes = repository.generate(count: 2)

      expect(repository.claim?(code: codes.first.downcase, user_id: alice.id)).to be(true)
      expect(repository.available?(codes.first)).to be(false)
      expect(repository.claim?(code: codes.first, user_id: bob.id)).to be(false)
      expect(repository.counts).to eq(BoardgamesVoting::SignupInviteCodes::Counts.new(available: 1, used: 1, total: 2))
    end

    it "rejects blank and unknown codes" do
      expect(repository.available?("   ")).to be(false)
      expect(repository.claim?(code: "UNKNOWN-CODE", user_id: alice.id)).to be(false)
    end
  end
end
