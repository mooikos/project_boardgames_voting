# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Web do
  include Rack::Test::Methods

  include_context "with sample voting app"

  let(:other_user) do
    app.authenticator.register(email: "bob@example.test", password: default_user_password, display_name: "Bob")
  end

  describe "GET /users/me/group_invitations" do
    before { sign_in }

    it "lists pending invitations for the signed-in user with a refresh hint" do
      group = app.groups_repo.create(name: "Friday Night", creator_id: other_user.id)
      app.group_invitations_repo.invite(group_id: group.id, inviter_id: other_user.id, invitee_id: default_user.id)

      get "/users/me/group_invitations"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Group Invitations")
      expect(last_response.body).to include("Refresh this page")
      expect(last_response.body).to include("Friday Night")
      expect(last_response.body).to include("Invited by Bob")
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new" do
        get "/users/me/group_invitations"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end
  end

  describe "DELETE /users/me/group_invitations/:id" do
    before { sign_in }

    it "declines the signed-in user's invitation and redirects back to the inbox" do
      group = app.groups_repo.create(name: "Friday Night", creator_id: other_user.id)
      invite_id = app.group_invitations_repo.invite(
        group_id: group.id,
        inviter_id: other_user.id,
        invitee_id: default_user.id
      )

      delete "/users/me/group_invitations/#{invite_id}"

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/users/me/group_invitations")
      expect(app.group_invitations_repo.count_for_invitee(default_user.id)).to eq(0)
    end

    it "returns 404 without deleting another user's invitation" do
      group = app.groups_repo.create(name: "Friday Night", creator_id: default_user.id)
      invite_id = app.group_invitations_repo.invite(
        group_id: group.id,
        inviter_id: default_user.id,
        invitee_id: other_user.id
      )

      delete "/users/me/group_invitations/#{invite_id}"

      expect(last_response.status).to eq(404)
      expect(app.group_invitations_repo.count_for_invitee(other_user.id)).to eq(1)
    end

    it "returns 400 when the invitation ID is not a positive integer" do
      delete "/users/me/group_invitations/not-an-id"

      expect(last_response.status).to eq(400)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new" do
        delete "/users/me/group_invitations/1"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end
  end
end
