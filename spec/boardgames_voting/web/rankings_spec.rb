# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Web do
  include Rack::Test::Methods

  include_context "with sample voting app"

  describe "GET /rankings" do
    before do
      sign_in
      record_vote(wingspan, azul, outcome: :left)
    end

    it "orders the preferred game ahead of the other and hides uncompared games" do
      uncompared = boardgames_repo.create(bgg_id: 13, name: "Catan")

      get "/rankings"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("score: 1", "1 comparison(s)")
      expect(last_response.body).to include("href=\"/votes?boardgame_id=#{wingspan.id}\"")
      expect(last_response.body).not_to include(uncompared.name)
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

    context "when the user has marked a game as unplayed" do
      let(:brass) { boardgames_repo.create(bgg_id: 224_517, name: "Brass: Birmingham") }

      before do
        brass
        app.users_unplayed_repo.mark(user_id: default_user.id, boardgame_id: brass.id)
      end

      it "lists unplayed games separately with a jump button and Include again restore form" do
        get "/rankings"

        expect(last_response.status).to eq(200)
        expect(last_response.body).to include(
          "How choices shape your rankings", "Unplayed games (1)", "#unplayed-games"
        )
        expect(last_response.body).to include("<h2>Unplayed games</h2>", brass.name, "Include again")
        expect(last_response.body).to include("action=\"/users/me/unplayed/#{brass.id}\"")
      end

      it "shows a one-time notice after restoring an unplayed game" do
        delete "/users/me/unplayed/#{brass.id}"
        follow_redirect!

        expect(last_response.body).to include("#{brass.name} is available for comparisons again.")

        get "/rankings"
        expect(last_response.body).not_to include("#{brass.name} is available for comparisons again.")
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
