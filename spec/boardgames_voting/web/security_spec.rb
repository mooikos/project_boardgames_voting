# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Web do
  include Rack::Test::Methods

  include_context "with sample voting app"

  describe "security headers" do
    it "sets restrictive security headers and CSP on responses" do
      get "/boardgames"

      expect(last_response.status).to eq(200)
      expect(last_response.headers["x-content-type-options"]).to eq("nosniff")
      expect(last_response.headers["x-frame-options"]).to eq("DENY")
      expect(last_response.headers["referrer-policy"]).to eq("strict-origin-when-cross-origin")
      expect(last_response.headers["content-security-policy"]).to include(
        "default-src 'self'",
        "img-src 'self' https://cf.geekdo-images.com data:",
        "frame-ancestors 'none'"
      )
    end
  end

  describe "input length limits" do
    it "rejects overly long display names and passwords exceeding bcrypt's 72-byte cap" do
      post "/users", email: "long@example.test", password: "a" * 73, display_name: "Alice"
      expect(last_response.status).to eq(422)
      expect(last_response.body).to include("at most 72 bytes")

      post "/users", email: "long@example.test", password: default_user_password, display_name: "A" * 81
      expect(last_response.status).to eq(422)
      expect(last_response.body).to include("at most 80 characters")
    end
  end

  describe "CSRF protection" do
    it "rejects state-changing requests missing a valid authenticity token with 403" do
      sign_in
      header "X-CSRF-Token", nil

      post "/groups", name: "CSRF Test"

      expect(last_response.status).to eq(403)
      expect(app.groups_repo.for_user(default_user.id)).to be_empty
    end

    it "redirects signed-out stale form posts to /sessions/new with an expired-session notice" do
      header "X-CSRF-Token", nil

      post "/votes", left_id: wingspan.id, right_id: azul.id, outcome: "left"
      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/sessions/new")

      follow_redirect!
      expect(last_response.body).to include("Your session expired. Please log in again.")
      expect(votes_repo.for_voter(default_user.id)).to be_empty
    end

    it "issues persistent session cookies with an explicit expiry date" do
      get "/sessions/new"

      expect(last_response.headers["set-cookie"]).to match(/expires=/i)
    end
  end
end
