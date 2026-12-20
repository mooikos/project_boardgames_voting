# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Web do
  include Rack::Test::Methods

  include_context "with sample voting app"

  describe "GET /boardgames" do
    it "lists boardgames currently saved in the database including cached BGG metadata" do
      metadata = BoardgamesVoting::Bgg::Metadata.new(
        min_players: 2, max_players: 5, min_playtime: 60, max_playtime: 150, complexity: 3.97
      )
      boardgames_repo.create(bgg_id: 120_677, name: "Terra Mystica", metadata:)

      get "/boardgames"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Boardgames", wingspan.name, azul.name, 'href="/boardgames/new"')
      expect(last_response.body).to include("2–5 players", "60–150 min", "Complexity 4.0/5")
    end

    it "links each boardgame to its BoardGameGeek page and hides ownership controls when signed out" do
      get "/boardgames"

      expect(last_response.body).to include(wingspan.bgg_url, azul.bgg_url)
      expect(last_response.body).not_to include("Show only owned by me", 'action="/users/me/owned"')
    end

    it "shows ownership checkboxes when signed in and filters to owned games when owned_only=1" do
      app.users_owned_repo.mark(user_id: default_user.id, boardgame_id: wingspan.id)
      sign_in

      get "/boardgames"
      expect(last_response.body).to include(
        "Show only owned by me (1)",
        "action=\"/users/me/owned/#{wingspan.id}\"",
        'action="/users/me/owned"'
      )

      get "/boardgames", owned_only: "1"
      expect(last_response.status).to eq(200)
      expect(last_response.body).to include(wingspan.name)
      expect(last_response.body).not_to include(azul.name)
    end

    it "paginates beyond 50 games while keeping voting, history, and rankings working for late-alphabet games" do
      now = Time.now.utc
      TEST_DB[:boardgames].multi_insert(
        (1..50).map { |i| { bgg_id: 900_000 + i, name: format("Game %02d", i), created_at: now, updated_at: now } }
      )
      zeta = boardgames_repo.create(bgg_id: 999_999, name: "Zeta Game")
      group = app.groups_repo.create(name: "Big Catalog Crew", creator_id: default_user.id)
      record_vote(zeta, azul, outcome: :left)
      sign_in

      get "/boardgames", page: 2
      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Zeta Game", "Page 2 of 2")

      %W[/votes/new /votes /rankings /groups/#{group.id}/recommender].each do |path|
        get path
        expect(last_response.status).to eq(200)
      end
    end
  end

  describe "GET /boardgames/new" do
    before { sign_in }

    it "renders the search form page without calling BGG on load" do
      expect(bgg_client).not_to receive(:search)

      get "/boardgames/new"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Add a boardgame")
      expect(last_response.body).to include("/javascripts/boardgames_new.js")
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new" do
        get "/boardgames/new"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end
  end

  describe "POST /boardgames" do
    let(:terra_details) do
      BoardgamesVoting::Bgg::GameDetails.new(
        bgg_id: 120_677,
        name: "Terra Mystica",
        thumbnail_url: "https://example.test/tm-thumb.jpg",
        image_url: "https://example.test/tm.jpg"
      )
    end

    before { sign_in }

    it "fetches game details from BGG, persists the boardgame, and redirects to /boardgames" do
      expect(bgg_client).to receive(:fetch_game).with(bgg_id: terra_details.bgg_id).and_return(terra_details)

      post "/boardgames", bgg_id: terra_details.bgg_id.to_s

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/boardgames")
      saved = boardgames_repo.find_by_bgg_id(terra_details.bgg_id)
      expect(saved.name).to eq(terra_details.name)
      expect(saved.thumbnail_url).to eq(terra_details.thumbnail_url)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new without calling BGG" do
        expect(bgg_client).not_to receive(:fetch_game)

        post "/boardgames", bgg_id: terra_details.bgg_id.to_s

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end

    context "when BGG has no details for the requested ID" do
      it "returns 404 instead of silently succeeding" do
        expect(bgg_client).to receive(:fetch_game).with(bgg_id: terra_details.bgg_id).and_return(nil)

        post "/boardgames", bgg_id: terra_details.bgg_id.to_s

        expect(last_response.status).to eq(404)
        expect(last_response.body).to include("Boardgame not found")
      end
    end

    context "when bgg_id is not a valid integer" do
      it "returns 400 without calling BGG" do
        expect(bgg_client).not_to receive(:fetch_game)

        post "/boardgames", bgg_id: "not-a-number"

        expect(last_response.status).to eq(400)
        expect(last_response.body).to include("Invalid boardgame ID")
      end
    end

    context "when BoardGameGeek is unavailable" do
      it "returns 502 with a friendly error page" do
        expect(bgg_client).to receive(:fetch_game).with(bgg_id: terra_details.bgg_id)
          .and_raise(BoardgamesVoting::Bgg::RequestError, "HTTP 500")

        post "/boardgames", bgg_id: terra_details.bgg_id.to_s

        expect(last_response.status).to eq(502)
        expect(last_response.body).to include("BoardGameGeek unavailable")
      end
    end

    context "when a stale tab or concurrent request adds an existing game" do
      it "skips BGG lookup and avoids creating a duplicate" do
        expect(bgg_client).not_to receive(:fetch_game)

        post "/boardgames", bgg_id: wingspan.bgg_id.to_s

        expect(last_response).to be_redirect
        expect(boardgames_repo.all.size).to eq(2)
      end
    end
  end
end
