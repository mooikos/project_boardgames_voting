# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Web do
  include Rack::Test::Methods

  include_context "with sample voting app"

  describe "POST /users/me/owned" do
    before { sign_in }

    it "marks the boardgame owned for the signed-in user and redirects to /boardgames" do
      post "/users/me/owned", boardgame_id: wingspan.id, page: "2", owned_only: "1"

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/boardgames?page=2&owned_only=1")
      expect(app.users_owned_repo.boardgame_ids_for_user(default_user.id)).to eq(Set[wingspan.id])
    end

    it "returns 400 when boardgame_id is not a positive integer" do
      post "/users/me/owned", boardgame_id: "abc"

      expect(last_response.status).to eq(400)
    end

    it "returns 404 when the boardgame does not exist" do
      post "/users/me/owned", boardgame_id: 999_999

      expect(last_response.status).to eq(404)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new without marking the game owned" do
        post "/users/me/owned", boardgame_id: wingspan.id

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
        expect(app.users_owned_repo.boardgame_ids_for_user(default_user.id)).to be_empty
      end
    end
  end

  describe "PATCH /users/me/owned/:boardgame_id" do
    before { sign_in }

    it "updates and clears expanded_max_players for an owned game while preserving query params" do
      app.users_owned_repo.mark(user_id: default_user.id, boardgame_id: wingspan.id)

      patch "/users/me/owned/#{wingspan.id}", expanded_max_players: "7", owned_only: "1"
      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/boardgames?owned_only=1")
      expect(app.users_owned_repo.expanded_max_players_for_user(default_user.id)).to eq(wingspan.id => 7)

      patch "/users/me/owned/#{wingspan.id}", expanded_max_players: ""
      expect(app.users_owned_repo.expanded_max_players_for_user(default_user.id)).to eq({})
    end

    it "returns 400 for invalid player counts and 404 when the game is not owned" do
      app.users_owned_repo.mark(user_id: default_user.id, boardgame_id: wingspan.id)

      patch "/users/me/owned/#{wingspan.id}", expanded_max_players: "120"
      expect(last_response.status).to eq(400)

      patch "/users/me/owned/#{azul.id}", expanded_max_players: "6"
      expect(last_response.status).to eq(404)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new" do
        patch "/users/me/owned/#{wingspan.id}", expanded_max_players: "7"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end
  end

  describe "DELETE /users/me/owned/:boardgame_id" do
    before { sign_in }

    it "removes ownership for the signed-in user and preserves catalog query params on redirect" do
      app.users_owned_repo.mark(user_id: default_user.id, boardgame_id: wingspan.id)

      delete "/users/me/owned/#{wingspan.id}", owned_only: "1"

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/boardgames?owned_only=1")
      expect(app.users_owned_repo.boardgame_ids_for_user(default_user.id)).to be_empty
    end

    it "returns 400 when boardgame_id is not a positive integer" do
      delete "/users/me/owned/not-a-number"

      expect(last_response.status).to eq(400)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new without unmarking the game" do
        app.users_owned_repo.mark(user_id: default_user.id, boardgame_id: wingspan.id)

        delete "/users/me/owned/#{wingspan.id}"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
        expect(app.users_owned_repo.boardgame_ids_for_user(default_user.id)).to eq(Set[wingspan.id])
      end
    end
  end
end
