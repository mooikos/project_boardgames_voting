# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Web do
  include Rack::Test::Methods

  include_context "with sample voting app"

  def record_vote_at(left, right, outcome:, recorded_at:)
    votes_repo.record(voter_id: default_user.id, vote: build_vote(left, right, outcome:), recorded_at:)
  end

  def register_other_user
    app.authenticator.register(email: "other@example.test", password: default_user_password, display_name: "Other")
  end

  def response_text
    last_response.body.gsub(/<[^>]+>/, " ").gsub(/\s+/, " ")
  end

  describe "GET /votes" do
    before { sign_in }

    it "lists only the signed-in user's comparisons newest-first with Edit and Delete controls" do
      brass = boardgames_repo.create(bgg_id: 224_517, name: "Brass: Birmingham")
      record_vote_at(wingspan, azul, outcome: :left, recorded_at: Time.utc(2026, 1, 1, 10, 0, 0))
      record_vote_at(azul, brass, outcome: :skip, recorded_at: Time.utc(2026, 1, 2, 10, 0, 0))
      record_vote(wingspan, brass, outcome: :right, voter: register_other_user)

      get "/votes"

      expect(last_response.status).to eq(200)
      expect(response_text).to include(
        "Preferred #{wingspan.name} over #{azul.name}", "Edit", "Delete",
        "2026-01-01 10:00 UTC", "2026-01-02 10:00 UTC"
      )
      expect(response_text).to include("Skipped #{azul.name} vs #{brass.name}", "How choices shape your rankings")
      expect(response_text).not_to include("Preferred #{brass.name} over #{wingspan.name}")
      expect(response_text.index("Skipped #{azul.name}")).to be < response_text.index("Preferred #{wingspan.name}")
    end

    it "filters comparisons by boardgame_id" do
      brass = boardgames_repo.create(bgg_id: 224_517, name: "Brass: Birmingham")
      record_vote(wingspan, azul, outcome: :left)
      record_vote(azul, brass, outcome: :right)

      get "/votes", boardgame_id: brass.id

      expect(last_response.status).to eq(200)
      expect(response_text).to include("Preferred #{brass.name} over #{azul.name}")
      expect(response_text).not_to include("Preferred #{wingspan.name} over #{azul.name}")
    end

    it "paginates comparisons across pages" do
      extra_games = (1..5).map { |num| boardgames_repo.create(bgg_id: 900_000 + num, name: "Game #{num}") }
      all_games = [wingspan, azul, *extra_games]
      all_games.combination(2).each_with_index do |(left, right), index|
        votes_repo.record(
          voter_id: default_user.id,
          vote: build_vote(left, right, outcome: :left),
          recorded_at: Time.utc(2026, 1, 1, 0, index, 0)
        )
      end

      get "/votes", page: 2

      expect(last_response.status).to eq(200)
      expect(response_text).to include("Page 2 of 2")
      expect(response_text).to include("Preferred #{wingspan.name} over #{azul.name}")
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new" do
        get "/votes"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end
  end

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

      it "displays a completion message with links to rankings and comparisons" do
        get "/votes/new"

        expect(last_response.status).to eq(200)
        expect(last_response.body).to include("All pairs compared!", 'href="/rankings"', 'href="/votes"')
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

  describe "GET /votes/:id/edit" do
    before { sign_in }

    it "renders the edit form for the signed-in user's vote" do
      record_vote(wingspan, azul, outcome: :left)
      recorded = votes_repo.list_for_voter(voter_id: default_user.id).first

      get "/votes/#{recorded.id}/edit"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Edit Comparison", wingspan.name, azul.name, "Save change")
    end

    it "returns 404 when the vote belongs to another user" do
      other = register_other_user
      record_vote(wingspan, azul, outcome: :left, voter: other)
      recorded = votes_repo.list_for_voter(voter_id: other.id).first

      get "/votes/#{recorded.id}/edit"

      expect(last_response.status).to eq(404)
    end

    it "returns 400 when the vote ID is not a positive integer" do
      get "/votes/not-an-id/edit"

      expect(last_response.status).to eq(400)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new" do
        get "/votes/1/edit"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end
  end

  describe "PATCH /votes/:id" do
    before { sign_in }

    it "updates the outcome for the signed-in user and redirects to /votes" do
      record_vote(wingspan, azul, outcome: :left)
      recorded = votes_repo.list_for_voter(voter_id: default_user.id).first

      patch "/votes/#{recorded.id}", outcome: "right"

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/votes")
      expect(votes_repo.find_for_voter(id: recorded.id, voter_id: default_user.id).outcome).to eq(:right)
    end

    it "returns 400 when the outcome is invalid" do
      record_vote(wingspan, azul, outcome: :left)
      recorded = votes_repo.list_for_voter(voter_id: default_user.id).first

      patch "/votes/#{recorded.id}", outcome: "invalid"

      expect(last_response.status).to eq(400)
    end

    it "returns 404 without modifying another user's vote" do
      other = register_other_user
      record_vote(wingspan, azul, outcome: :left, voter: other)
      recorded = votes_repo.list_for_voter(voter_id: other.id).first

      patch "/votes/#{recorded.id}", outcome: "skip"

      expect(last_response.status).to eq(404)
      expect(votes_repo.find_for_voter(id: recorded.id, voter_id: other.id).outcome).to eq(:left)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new" do
        patch "/votes/1", outcome: "skip"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end
  end

  describe "DELETE /votes/:id" do
    before { sign_in }

    it "deletes the signed-in user's vote and redirects to /votes" do
      record_vote(wingspan, azul, outcome: :left)
      recorded = votes_repo.list_for_voter(voter_id: default_user.id).first

      delete "/votes/#{recorded.id}"

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/votes")
      expect(votes_repo.for_voter(default_user.id)).to be_empty
    end

    it "returns 404 without deleting another user's vote" do
      other = register_other_user
      record_vote(wingspan, azul, outcome: :left, voter: other)
      recorded = votes_repo.list_for_voter(voter_id: other.id).first

      delete "/votes/#{recorded.id}"

      expect(last_response.status).to eq(404)
      expect(votes_repo.for_voter(other.id).size).to eq(1)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new" do
        delete "/votes/1"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end
  end
end
