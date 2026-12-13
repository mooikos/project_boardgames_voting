# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Web do
  include Rack::Test::Methods

  include_context "with sample voting app"

  describe "GET /vote" do
    before { sign_in }

    it "displays two boardgames to compare" do
      get "/vote"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Which would you rather play?")
      expect(last_response.body).to include(wingspan.name)
      expect(last_response.body).to include(azul.name)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /login" do
        get "/vote"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/login")
      end
    end

    context "when a pair has already been compared" do
      let(:brass) { boardgames_repo.create(bgg_id: 224_517, name: "Brass: Birmingham") }

      before do
        brass
        record_vote(azul, wingspan, outcome: :left)
      end

      it "displays an uncompared pair instead of repeating the compared pair" do
        get "/vote"

        expect(last_response.status).to eq(200)
        expect(last_response.body).to include(brass.name)
      end
    end

    context "when all pairs have been compared" do
      before { record_vote(wingspan, azul, outcome: :left) }

      it "displays a completion message" do
        get "/vote"

        expect(last_response.status).to eq(200)
        expect(last_response.body).to include("All pairs compared!")
      end
    end

    context "when another user has compared all pairs" do
      before do
        other_user = app.authenticator.register(
          email: "other@example.test",
          password: default_user_password,
          display_name: "Other"
        )
        record_vote(wingspan, azul, outcome: :left, voter: other_user)
      end

      it "still shows the uncompared pair for the signed-in user" do
        get "/vote"

        expect(last_response.status).to eq(200)
        expect(last_response.body).to include(wingspan.name)
        expect(last_response.body).to include(azul.name)
      end
    end

    context "when fewer than 2 games exist in the database" do
      before { TEST_DB[:boardgames].delete }

      it "displays an insufficient games message" do
        get "/vote"

        expect(last_response.status).to eq(200)
        expect(last_response.body).to include("Need at least 2 games to compare.")
      end
    end
  end

  describe "POST /vote" do
    before { sign_in }

    it "persists the preferred game for the signed-in user" do
      post "/vote", left_id: wingspan.id, right_id: azul.id, direction: "left"

      expect(votes_repo.for_voter(default_user.id)).to eq([build_vote(wingspan, azul, outcome: :left)])
    end

    it "redirects back to /vote" do
      post "/vote", left_id: wingspan.id, right_id: azul.id, direction: "left"

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/vote")
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /login without recording a vote" do
        post "/vote", left_id: wingspan.id, right_id: azul.id, direction: "left"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/login")
        expect(votes_repo.for_voter(default_user.id)).to be_empty
      end
    end
  end
end
