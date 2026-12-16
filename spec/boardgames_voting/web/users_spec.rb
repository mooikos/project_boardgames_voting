# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Web do
  include Rack::Test::Methods

  subject(:app) do
    auth = authenticator

    Class.new(BoardgamesVoting::Web) do
      set :environment, :test
      set :raise_errors, true
      set :show_exceptions, false
      set :authenticator, auth
    end
  end

  let(:authenticator) { instance_double(BoardgamesVoting::Auth::Authenticator) }
  let(:user) { BoardgamesVoting::Auth::User.new(id: 42, email: "alex@example.test", display_name: "Alex") }

  describe "GET /users/new" do
    it "renders the sign up form" do
      get "/users/new"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Sign up")
      expect(last_response.body).to include('action="/users"')
    end
  end

  describe "POST /users" do
    let(:password) { "secret1234" }

    it "registers the user, stores user_id in the session, and redirects to /votes/new" do
      expect(authenticator).to receive(:register)
        .with(email: user.email, password:, display_name: user.display_name)
        .and_return(user)

      post "/users", email: user.email, password:, display_name: user.display_name

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/votes/new")
      expect(last_request.env["rack.session"][:user_id]).to eq(user.id)
    end

    it "returns 422 with an error message when registration fails validation" do
      expect(authenticator).to receive(:register)
        .with(email: user.email, password: "short", display_name: user.display_name)
        .and_raise(BoardgamesVoting::Auth::ValidationError, "Password must be at least 8 characters.")

      post "/users", email: user.email, password: "short", display_name: user.display_name

      expect(last_response.status).to eq(422)
      expect(last_response.body).to include("Password must be at least 8 characters.")
    end

    it "returns 422 with an error message when the email is already registered" do
      expect(authenticator).to receive(:register)
        .with(email: user.email, password:, display_name: user.display_name)
        .and_raise(BoardgamesVoting::Auth::DuplicateEmailError, "An account with that email already exists.")

      post "/users", email: user.email, password:, display_name: user.display_name

      expect(last_response.status).to eq(422)
      expect(last_response.body).to include("An account with that email already exists.")
    end
  end

  context "when REQUIRE_SIGNUP_INVITE is enabled" do
    subject(:app) do
      db = TEST_DB
      Class.new(BoardgamesVoting::Web) do
        set :environment, :test
        set :raise_errors, true
        set :show_exceptions, false
        set :db, db

        def self.require_signup_invite?
          true
        end
      end
    end

    let(:invite_code) { app.signup_invite_codes_repo.generate(count: 1).first }

    it "shows the invite code field on GET /users/new" do
      get "/users/new"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include('name="invite_code"')
    end

    it "consumes a valid single-use invite code and rejects reusing it" do
      post("/users", email: "first@example.test", password: "secret-password", display_name: "First", invite_code:)

      expect(last_response).to be_redirect
      expect(app.signup_invite_codes_repo.available?(invite_code)).to be(false)

      post("/users", email: "second@example.test", password: "secret-password", display_name: "Second", invite_code:)

      expect(last_response.status).to eq(422)
      expect(last_response.body).to include("A valid, unused invite code is required.")
      expect(app.users_repo.find_credentials_by_email("second@example.test")).to be_nil
    end
  end
end
