# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Web do
  include Rack::Test::Methods

  include_context "with sample voting app"

  describe "GET /votes/new" do
    before { sign_in }

    it "displays two boardgames to compare" do
      get "/votes/new"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Which would you rather play?")
      expect(last_response.body).to include(wingspan.name)
      expect(last_response.body).to include(azul.name)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new" do
        get "/votes/new"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end

    context "when a pair has already been compared" do
      let(:brass) { boardgames_repo.create(bgg_id: 224_517, name: "Brass: Birmingham") }

      before do
        brass
        record_vote(azul, wingspan, outcome: :left)
      end

      it "displays an uncompared pair instead of repeating the compared pair" do
        get "/votes/new"

        expect(last_response.status).to eq(200)
        expect(last_response.body).to include(brass.name)
      end
    end

    context "when all pairs have been compared" do
      before { record_vote(wingspan, azul, outcome: :left) }

      it "displays a completion message" do
        get "/votes/new"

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
        get "/votes/new"

        expect(last_response.status).to eq(200)
        expect(last_response.body).to include(wingspan.name)
        expect(last_response.body).to include(azul.name)
      end
    end

    context "when the user has marked a game as unplayed" do
      let(:brass) { boardgames_repo.create(bgg_id: 224_517, name: "Brass: Birmingham") }

      before do
        brass
        app.users_unplayed_repo.mark(user_id: default_user.id, boardgame_id: wingspan.id)
      end

      it "skips matchups containing the unplayed game" do
        get "/votes/new"

        expect(last_response.status).to eq(200)
        expect(last_response.body).to include(azul.name, brass.name)
        expect(last_response.body).not_to include(wingspan.name)
      end
    end

    context "when fewer than 2 games exist in the database" do
      before { TEST_DB[:boardgames].delete }

      it "displays an insufficient games message" do
        get "/votes/new"

        expect(last_response.status).to eq(200)
        expect(last_response.body).to include("Need at least 2 games to compare.")
      end
    end
  end

  describe "POST /votes" do
    before { sign_in }

    it "persists the preferred game for the signed-in user" do
      post "/votes", left_id: wingspan.id, right_id: azul.id, outcome: "left"

      expect(votes_repo.for_voter(default_user.id)).to eq([build_vote(wingspan, azul, outcome: :left)])
    end

    it "persists a skipped pair for the signed-in user" do
      post "/votes", left_id: wingspan.id, right_id: azul.id, outcome: "skip"

      expect(votes_repo.for_voter(default_user.id)).to eq([build_vote(wingspan, azul, outcome: :skip)])
    end

    it "redirects back to /votes/new" do
      post "/votes", left_id: wingspan.id, right_id: azul.id, outcome: "left"

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/votes/new")
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new without recording a vote" do
        post "/votes", left_id: wingspan.id, right_id: azul.id, outcome: "left"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
        expect(votes_repo.for_voter(default_user.id)).to be_empty
      end
    end
  end
end
