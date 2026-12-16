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

  describe "GET /sessions/new" do
    it "renders the log in form" do
      get "/sessions/new"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Log in")
      expect(last_response.body).to include('action="/sessions"')
    end
  end

  describe "POST /sessions" do
    let(:password) { "secret1234" }

    it "authenticates the user, stores user_id in the session, and redirects to /votes/new" do
      expect(authenticator).to receive(:authenticate)
        .with(email: user.email, password:)
        .and_return(user)

      post("/sessions", email: user.email, password:)

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/votes/new")
      expect(last_request.env["rack.session"][:user_id]).to eq(user.id)
    end

    it "returns 401 with a generic error message when credentials are invalid" do
      expect(authenticator).to receive(:authenticate)
        .with(email: user.email, password: "wrong-password")
        .and_raise(BoardgamesVoting::Auth::InvalidCredentialsError, "Invalid email or password.")

      post("/sessions", email: user.email, password: "wrong-password")

      expect(last_response.status).to eq(401)
      expect(last_response.body).to include("Invalid email or password.")
    end
  end

  describe "DELETE /sessions" do
    it "clears the session and redirects to /sessions/new" do
      post "/sessions", { _method: "delete" }, { "rack.session" => csrf_session(user_id: user.id) }

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/sessions/new")
      expect(last_request.env["rack.session"][:user_id]).to be_nil
    end
  end
end
