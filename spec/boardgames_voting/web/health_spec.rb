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
    it "redirects to /vote" do
      get "/"

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/vote")
    end
  end
end
