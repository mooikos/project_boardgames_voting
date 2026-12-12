# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Auth::Authenticator do
  subject(:authenticator) { described_class.new(users_repo:) }

  let(:users_repo) { BoardgamesVoting::Users::Repository.new(TEST_DB) }
  let(:email) { "alex@example.test" }
  let(:password) { "secret1234" }
  let(:display_name) { "Alex" }

  describe "#register" do
    it "normalizes email, hashes the password with bcrypt, and returns a User" do
      user = authenticator.register(email: "  Alex@Example.Test ", password:, display_name: " Alex ")

      expect(user.email).to eq(email)
      expect(user.display_name).to eq(display_name)
      credentials = users_repo.find_credentials_by_email(email)
      expect(credentials.password_digest).not_to eq(password)
      expect(BCrypt::Password.new(credentials.password_digest)).to eq(password)
    end

    it "raises ValidationError when display_name is blank" do
      expect { authenticator.register(email:, password:, display_name: "   ") }
        .to raise_error(BoardgamesVoting::Auth::ValidationError, /display name/i)
    end

    it "raises ValidationError when email format is invalid" do
      expect { authenticator.register(email: "not-an-email", password:, display_name:) }
        .to raise_error(BoardgamesVoting::Auth::ValidationError, /email/i)
    end

    it "raises ValidationError when password is shorter than 8 characters" do
      expect { authenticator.register(email:, password: "short", display_name:) }
        .to raise_error(BoardgamesVoting::Auth::ValidationError, /8 characters/i)
    end

    it "raises DuplicateEmailError when an email is already registered regardless of case" do
      authenticator.register(email:, password:, display_name:)

      expect { authenticator.register(email: email.upcase, password:, display_name: "Other") }
        .to raise_error(BoardgamesVoting::Auth::DuplicateEmailError)
    end
  end

  describe "#authenticate" do
    before { authenticator.register(email:, password:, display_name:) }

    it "returns the User for valid credentials regardless of email case" do
      user = authenticator.authenticate(email: "  ALEX@EXAMPLE.TEST ", password:)

      expect(user.email).to eq(email)
      expect(user.display_name).to eq(display_name)
    end

    it "raises InvalidCredentialsError when the password is wrong" do
      expect { authenticator.authenticate(email:, password: "wrong-password") }
        .to raise_error(BoardgamesVoting::Auth::InvalidCredentialsError, "Invalid email or password.")
    end

    it "raises InvalidCredentialsError when the email is unknown" do
      expect { authenticator.authenticate(email: "unknown@example.test", password:) }
        .to raise_error(BoardgamesVoting::Auth::InvalidCredentialsError, "Invalid email or password.")
    end
  end

  describe "#find_user" do
    it "returns the persisted User by id" do
      created = authenticator.register(email:, password:, display_name:)

      expect(authenticator.find_user(created.id)).to eq(created)
    end

    it "returns nil when no user matches" do
      expect(authenticator.find_user(999_999)).to be_nil
    end
  end
end
