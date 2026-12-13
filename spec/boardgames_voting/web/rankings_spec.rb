# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Web do
  include Rack::Test::Methods

  include_context "with sample voting app"

  describe "GET /rankings" do
    before do
      sign_in
      record_vote(wingspan, azul, outcome: :left)
    end

    it "orders the preferred game ahead of the other" do
      get "/rankings"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("score: 1")
      expect(last_response.body).to include("1 comparison(s)")
      expect(last_response.body.index(wingspan.name)).to be < last_response.body.index(azul.name)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new" do
        get "/rankings"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end

    context "when fewer than 2 games exist in the database" do
      before { TEST_DB[:boardgames].delete }

      it "renders an empty state instead of raising an error" do
        get "/rankings"

        expect(last_response.status).to eq(200)
        expect(last_response.body).to include("Need at least 2 games to build rankings.")
      end
    end
  end
end
