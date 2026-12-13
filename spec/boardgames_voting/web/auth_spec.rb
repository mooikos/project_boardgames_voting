# frozen_string_literal: true

require_relative "../../../lib/boardgames_voting/auth/authenticator"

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

  describe "GET /signup" do
    it "renders the sign up form" do
      get "/signup"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Sign up")
      expect(last_response.body).to include('action="/signup"')
    end
  end

  describe "POST /signup" do
    let(:password) { "secret1234" }

    it "registers the user, stores user_id in the session, and redirects to /votes/new" do
      expect(authenticator).to receive(:register)
        .with(email: user.email, password:, display_name: user.display_name)
        .and_return(user)

      post "/signup", email: user.email, password:, display_name: user.display_name

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/votes/new")
      expect(last_request.env["rack.session"][:user_id]).to eq(user.id)
    end

    it "returns 422 with an error message when registration fails validation" do
      expect(authenticator).to receive(:register)
        .with(email: user.email, password: "short", display_name: user.display_name)
        .and_raise(BoardgamesVoting::Auth::ValidationError, "Password must be at least 8 characters.")

      post "/signup", email: user.email, password: "short", display_name: user.display_name

      expect(last_response.status).to eq(422)
      expect(last_response.body).to include("Password must be at least 8 characters.")
    end

    it "returns 422 with an error message when the email is already registered" do
      expect(authenticator).to receive(:register)
        .with(email: user.email, password:, display_name: user.display_name)
        .and_raise(BoardgamesVoting::Auth::DuplicateEmailError, "An account with that email already exists.")

      post "/signup", email: user.email, password:, display_name: user.display_name

      expect(last_response.status).to eq(422)
      expect(last_response.body).to include("An account with that email already exists.")
    end
  end

  describe "GET /login" do
    it "renders the log in form" do
      get "/login"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Log in")
      expect(last_response.body).to include('action="/login"')
    end
  end

  describe "POST /login" do
    let(:password) { "secret1234" }

    it "authenticates the user, stores user_id in the session, and redirects to /votes/new" do
      expect(authenticator).to receive(:authenticate)
        .with(email: user.email, password:)
        .and_return(user)

      post("/login", email: user.email, password:)

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/votes/new")
      expect(last_request.env["rack.session"][:user_id]).to eq(user.id)
    end

    it "returns 401 with a generic error message when credentials are invalid" do
      expect(authenticator).to receive(:authenticate)
        .with(email: user.email, password: "wrong-password")
        .and_raise(BoardgamesVoting::Auth::InvalidCredentialsError, "Invalid email or password.")

      post("/login", email: user.email, password: "wrong-password")

      expect(last_response.status).to eq(401)
      expect(last_response.body).to include("Invalid email or password.")
    end
  end

  describe "POST /logout" do
    it "clears the session and redirects to /login" do
      post "/logout", {}, { "rack.session" => { user_id: user.id } }

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/login")
      expect(last_request.env["rack.session"][:user_id]).to be_nil
    end
  end
end
