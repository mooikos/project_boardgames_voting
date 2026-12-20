# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Web do
  include Rack::Test::Methods

  include_context "with sample voting app"

  def users_unplayed_repo
    app.users_unplayed_repo
  end

  describe "GET /users/me/unplayed" do
    before { sign_in }

    it "lists the signed-in user's unplayed games with Include again actions" do
      users_unplayed_repo.mark(user_id: default_user.id, boardgame_id: wingspan.id)

      get "/users/me/unplayed"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Unplayed Games", wingspan.name, "Include again")
      expect(last_response.body).to include("action=\"/users/me/unplayed/#{wingspan.id}\"")
    end

    it "shows a one-time notice after restoring an unplayed game" do
      users_unplayed_repo.mark(user_id: default_user.id, boardgame_id: wingspan.id)

      delete "/users/me/unplayed/#{wingspan.id}"
      follow_redirect!
      expect(last_response.body).to include("#{wingspan.name} is available for comparisons again.")

      get "/users/me/unplayed"
      expect(last_response.body).not_to include("#{wingspan.name} is available for comparisons again.")
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new" do
        get "/users/me/unplayed"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end
  end

  describe "POST /users/me/unplayed" do
    before { sign_in }

    it "marks the game unplayed, removes the user's votes for it, and redirects to /votes/new" do
      brass = boardgames_repo.create(bgg_id: 224_517, name: "Brass: Birmingham")
      other_user = app.authenticator.register(
        email: "other@example.test",
        password: default_user_password,
        display_name: "Other"
      )
      record_vote(wingspan, azul, outcome: :left)
      keep_vote = record_vote(azul, brass, outcome: :right)
      other_vote = record_vote(wingspan, azul, outcome: :left, voter: other_user)

      post "/users/me/unplayed", boardgame_id: wingspan.id

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/votes/new")
      expect(users_unplayed_repo.boardgame_ids_for_user(default_user.id)).to eq(Set[wingspan.id])
      expect(votes_repo.for_voter(default_user.id)).to eq([keep_vote])
      expect(votes_repo.for_voter(other_user.id)).to eq([other_vote])
    end

    it "returns 400 when boardgame_id is not a valid integer" do
      post "/users/me/unplayed", boardgame_id: "not-an-id"

      expect(last_response.status).to eq(400)
    end

    it "returns 404 when the boardgame does not exist" do
      post "/users/me/unplayed", boardgame_id: 999_999

      expect(last_response.status).to eq(404)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new without marking the game unplayed" do
        post "/users/me/unplayed", boardgame_id: wingspan.id

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
        expect(users_unplayed_repo.boardgame_ids_for_user(default_user.id)).to be_empty
      end
    end
  end

  describe "DELETE /users/me/unplayed/:boardgame_id" do
    before { sign_in }

    it "restores the boardgame for the signed-in user and redirects to /users/me/unplayed" do
      other_user = app.authenticator.register(
        email: "other@example.test",
        password: default_user_password,
        display_name: "Other"
      )
      users_unplayed_repo.mark(user_id: default_user.id, boardgame_id: wingspan.id)
      users_unplayed_repo.mark(user_id: other_user.id, boardgame_id: wingspan.id)

      delete "/users/me/unplayed/#{wingspan.id}"

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/users/me/unplayed")
      expect(users_unplayed_repo.boardgame_ids_for_user(default_user.id)).to be_empty
      expect(users_unplayed_repo.boardgame_ids_for_user(other_user.id)).to eq(Set[wingspan.id])
    end

    it "returns 400 when boardgame_id is not a valid integer" do
      delete "/users/me/unplayed/not-an-id"

      expect(last_response.status).to eq(400)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new without unmarking the game" do
        users_unplayed_repo.mark(user_id: default_user.id, boardgame_id: wingspan.id)

        delete "/users/me/unplayed/#{wingspan.id}"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
        expect(users_unplayed_repo.boardgame_ids_for_user(default_user.id)).to eq(Set[wingspan.id])
      end
    end
  end
end
