# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Web do
  include Rack::Test::Methods

  include_context "with sample voting app"

  let(:bob) do
    app.authenticator.register(email: "bob@example.test", password: default_user_password, display_name: "Bob")
  end

  def create_friday_group_with_bob
    group = app.groups_repo.create(name: "Friday Night", creator_id: default_user.id)
    app.groups_repo.add_member(group_id: group.id, user_id: bob.id)
    group
  end

  describe "GET /groups/:group_id/plays" do
    before { sign_in }

    it "lists logged plays newest-first with participants and notes" do
      group = create_friday_group_with_bob
      app.group_plays_repo.record(
        BoardgamesVoting::GroupPlays::NewPlay.new(
          group_id: group.id, boardgame_id: wingspan.id, played_on: "2026-12-10",
          participant_ids: [default_user.id, bob.id], recorded_by_user_id: default_user.id, notes: "Great game"
        )
      )

      get "/groups/#{group.id}/plays"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include(
        "Friday Night", 'aria-current="page">Play history</a>', "Wingspan", "2026-12-10", "Great game"
      )
      expect(last_response.body).to include("Bob", default_user.display_name)
    end

    it "returns 404 for non-members" do
      secret = app.groups_repo.create(name: "Secret", creator_id: bob.id)
      get "/groups/#{secret.id}/plays"
      expect(last_response.status).to eq(404)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new" do
        get "/groups/1/plays"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end
  end

  describe "GET /groups/:group_id/plays/new and POST /groups/:group_id/plays" do
    before { sign_in }

    it "pre-selects requested boardgame and participants on the new play form" do
      group = create_friday_group_with_bob

      get "/groups/#{group.id}/plays/new", boardgame_id: wingspan.id.to_s, participant_ids: [bob.id.to_s]

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Log a Play", %(<option value="#{wingspan.id}" selected>Wingspan</option>))
    end

    it "logs a play, clears unplayed marks for participants, and ignores non-member IDs" do
      group = create_friday_group_with_bob
      outsider = app.authenticator.register(
        email: "outsider@example.test", password: default_user_password, display_name: "Outsider"
      )
      app.users_unplayed_repo.mark(user_id: bob.id, boardgame_id: wingspan.id)

      post "/groups/#{group.id}/plays",
           boardgame_id: wingspan.id, played_on: "2026-12-15",
           participant_ids: [bob.id.to_s, outsider.id.to_s], notes: "Close match"

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/groups/#{group.id}/plays")
      expect(app.group_plays_repo.list_for_group(group.id).first.participant_names).to eq(["Bob"])
      expect(app.users_unplayed_repo.boardgame_ids_for_user(bob.id)).to be_empty
    end

    it "returns 422 when participants are missing or the boardgame is invalid" do
      group = create_friday_group_with_bob

      post "/groups/#{group.id}/plays", boardgame_id: wingspan.id, played_on: "2026-12-15", participant_ids: []
      expect(last_response.status).to eq(422)
      expect(last_response.body).to include("Select at least one participant.")

      post "/groups/#{group.id}/plays", boardgame_id: "", played_on: "2026-12-15", participant_ids: [bob.id.to_s]
      expect(last_response.status).to eq(422)
      expect(last_response.body).to include("Please select a boardgame from the catalog.")
    end
  end

  describe "DELETE /groups/:group_id/plays/:id" do
    before { sign_in }

    it "deletes a play scoped to the group and returns 404 when missing" do
      group = create_friday_group_with_bob
      play_id = app.group_plays_repo.record(
        BoardgamesVoting::GroupPlays::NewPlay.new(
          group_id: group.id, boardgame_id: wingspan.id, played_on: "2026-12-15",
          participant_ids: [default_user.id], recorded_by_user_id: default_user.id
        )
      )

      delete "/groups/#{group.id}/plays/#{play_id}"
      expect(last_response).to be_redirect
      expect(app.group_plays_repo.count_for_group(group.id)).to eq(0)

      delete "/groups/#{group.id}/plays/#{play_id}"
      expect(last_response.status).to eq(404)
    end
  end
end
