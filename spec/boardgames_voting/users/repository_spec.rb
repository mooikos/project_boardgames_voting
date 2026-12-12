# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Users::Repository do
  subject(:repository) { described_class.new(TEST_DB) }

  let(:email) { "alex@example.test" }
  let(:password_digest) { "hashed-password-placeholder" }
  let(:display_name) { "Alex" }

  describe "#create" do
    it "inserts a user and returns an Auth::User without exposing password_digest" do
      user = repository.create(email:, password_digest:, display_name:)

      expect(user).to be_a(BoardgamesVoting::Auth::User)
      expect(user.id).to be_a(Integer)
      expect(user.email).to eq(email)
      expect(user.display_name).to eq(display_name)
    end
  end

  describe "#find" do
    it "returns the matching Auth::User by id" do
      created = repository.create(email:, password_digest:, display_name:)

      expect(repository.find(created.id)).to eq(created)
    end

    it "returns nil when no user matches" do
      expect(repository.find(999_999)).to be_nil
    end
  end

  describe "#find_credentials_by_email" do
    it "returns user and password_digest for a matching email" do
      created = repository.create(email:, password_digest:, display_name:)
      credentials = repository.find_credentials_by_email(email)

      expect(credentials.user).to eq(created)
      expect(credentials.password_digest).to eq(password_digest)
    end

    it "returns nil when no user has that email" do
      expect(repository.find_credentials_by_email("missing@example.test")).to be_nil
    end
  end
end
