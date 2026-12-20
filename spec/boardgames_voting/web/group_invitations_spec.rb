# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Web do
  include Rack::Test::Methods

  include_context "with sample voting app"

  let(:bob) do
    app.authenticator.register(email: "bob@example.test", password: default_user_password, display_name: "Bob")
  end
  let(:charlie) do
    app.authenticator.register(email: "charlie@example.test", password: default_user_password, display_name: "Charlie")
  end

  describe "GET /groups/:group_id/invitations" do
    before { sign_in }

    it "lists pending invitations and recent group activity including left and removed events" do
      group = app.groups_repo.create(name: "Friday Night", creator_id: default_user.id)
      app.group_invitations_repo.invite(group_id: group.id, inviter_id: default_user.id, invitee_id: bob.id)
      app.groups_repo.add_member(group_id: group.id, user_id: charlie.id)
      app.groups_repo.remove_member(group_id: group.id, user_id: charlie.id, actor_id: charlie.id)

      get "/groups/#{group.id}/invitations"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include(
        "Friday Night",
        'aria-current="page">Invitations</a>',
        "Invited by #{default_user.display_name}"
      )
      expect(last_response.body).to include("Recent group activity", "#{default_user.display_name} invited Bob")
      expect(last_response.body).to include("Charlie left the group", "href=\"/groups/#{group.id}/invitations/new\"")
    end

    it "returns 404 when the signed-in user is not a member of the group" do
      group = app.groups_repo.create(name: "Secret Crew", creator_id: bob.id)

      get "/groups/#{group.id}/invitations"

      expect(last_response.status).to eq(404)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new" do
        get "/groups/1/invitations"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end
  end

  describe "GET /groups/:group_id/invitations/new" do
    before { sign_in }

    it "searches display names while excluding current members and pending invitees" do
      group = app.groups_repo.create(name: "Friday Night", creator_id: default_user.id)
      app.group_invitations_repo.invite(group_id: group.id, inviter_id: default_user.id, invitee_id: bob.id)
      bobby = app.authenticator.register(
        email: "bobby@example.test",
        password: default_user_password,
        display_name: "Bobby"
      )

      get "/groups/#{group.id}/invitations/new", query: "bob"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Invite to Friday Night", bobby.display_name)
      expect(last_response.body).not_to include(%(value="#{bob.id}"))
    end

    it "returns 404 when the signed-in user is not a member of the group" do
      group = app.groups_repo.create(name: "Secret Crew", creator_id: bob.id)

      get "/groups/#{group.id}/invitations/new"

      expect(last_response.status).to eq(404)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new" do
        get "/groups/1/invitations/new"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end
  end

  describe "POST /groups/:group_id/invitations" do
    before { sign_in }

    it "creates a pending invitation for a non-member and redirects back" do
      group = app.groups_repo.create(name: "Friday Night", creator_id: default_user.id)

      post "/groups/#{group.id}/invitations", invitee_id: charlie.id

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/groups/#{group.id}/invitations")
      expect(app.group_invitations_repo.invited_user_ids_for_group(group.id)).to eq(Set[charlie.id])
    end

    it "returns 404 when the caller is not a member of the group" do
      group = app.groups_repo.create(name: "Secret Crew", creator_id: bob.id)

      post "/groups/#{group.id}/invitations", invitee_id: charlie.id

      expect(last_response.status).to eq(404)
      expect(app.group_invitations_repo.invited_user_ids_for_group(group.id)).to be_empty
    end

    it "returns 400 when invitee_id is invalid" do
      group = app.groups_repo.create(name: "Friday Night", creator_id: default_user.id)

      post "/groups/#{group.id}/invitations", invitee_id: "bad"

      expect(last_response.status).to eq(400)
    end
  end

  describe "DELETE /groups/:group_id/invitations/:id" do
    before { sign_in }

    it "cancels a pending outgoing invitation and redirects back" do
      group = app.groups_repo.create(name: "Friday Night", creator_id: default_user.id)
      invite_id = app.group_invitations_repo.invite(
        group_id: group.id,
        inviter_id: default_user.id,
        invitee_id: bob.id
      )

      delete "/groups/#{group.id}/invitations/#{invite_id}"

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/groups/#{group.id}/invitations")
      expect(app.group_invitations_repo.invited_user_ids_for_group(group.id)).to be_empty
    end

    it "returns 404 when the caller is not a member of the group" do
      group = app.groups_repo.create(name: "Secret Crew", creator_id: bob.id)
      invite_id = app.group_invitations_repo.invite(group_id: group.id, inviter_id: bob.id, invitee_id: charlie.id)

      delete "/groups/#{group.id}/invitations/#{invite_id}"

      expect(last_response.status).to eq(404)
      expect(app.group_invitations_repo.invited_user_ids_for_group(group.id)).to eq(Set[charlie.id])
    end
  end
end
