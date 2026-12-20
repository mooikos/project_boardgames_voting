# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Web do
  include Rack::Test::Methods

  include_context "with sample voting app"

  describe "GET /up" do
    it "returns 200 ok when the database is reachable" do
      get "/up"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to eq("ok")
    end
  end

  describe "GET /" do
    it "renders the logged-out comparison showcase when signed out" do
      get "/"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include(
        "Which would you rather play?",
        "Meadows &amp; Mills",
        "Harbor Traders",
        "How it works",
        'href="/sessions/new"',
        'href="/boardgames"'
      )
    end

    it "redirects signed-in users directly to /votes/new" do
      sign_in

      get "/"

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/votes/new")
    end
  end

  describe "error handling" do
    it "returns a clean 404 page for unknown routes" do
      get "/does-not-exist"

      expect(last_response.status).to eq(404)
      expect(last_response.body).to include("Page not found")
    end

    it "returns a safe 500 page without leaking internal error details" do
      app.set :raise_errors, false
      expect(app.boardgames_repo).to receive(:all).and_raise(RuntimeError, "secret_internal_detail")

      get "/boardgames"

      expect(last_response.status).to eq(500)
      expect(last_response.body).to include("Something went wrong")
      expect(last_response.body).not_to include("secret_internal_detail")
    end
  end
end
