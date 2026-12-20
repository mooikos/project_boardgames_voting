# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Web do
  include Rack::Test::Methods

  include_context "with sample voting app"

  let(:other_user) do
    app.authenticator.register(email: "bob@example.test", password: default_user_password, display_name: "Bob")
  end

  describe "GET /groups/:group_id/members" do
    before { sign_in }

    it "renders group members inside the 5-tab group layout" do
      group = app.groups_repo.create(name: "Friday Night", creator_id: default_user.id)
      app.groups_repo.add_member(group_id: group.id, user_id: other_user.id)

      get "/groups/#{group.id}/members"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Friday Night", "Members (2)", "Bob", 'aria-current="page">Members</a>')
      expect(last_response.body).to include(
        "href=\"/groups/#{group.id}/recommender\"",
        "href=\"/groups/#{group.id}/plays\"",
        "href=\"/groups/#{group.id}/invitations\"",
        "href=\"/groups/#{group.id}/edit\""
      )
    end

    it "returns 404 for non-members and 400 for invalid group IDs" do
      secret = app.groups_repo.create(name: "Secret Crew", creator_id: other_user.id)
      get "/groups/#{secret.id}/members"
      expect(last_response.status).to eq(404)

      get "/groups/not-an-id/members"
      expect(last_response.status).to eq(400)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new" do
        get "/groups/1/members"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end
  end

  describe "POST /groups/:group_id/memberships" do
    before { sign_in }

    it "accepts a pending invitation, adds the user to the group, and redirects to the group page" do
      group = app.groups_repo.create(name: "Friday Night", creator_id: other_user.id)
      app.group_invitations_repo.invite(group_id: group.id, inviter_id: other_user.id, invitee_id: default_user.id)

      post "/groups/#{group.id}/memberships"

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/groups/#{group.id}")
      expect(app.groups_repo.member?(group_id: group.id, user_id: default_user.id)).to be(true)
      expect(app.group_invitations_repo.count_for_invitee(default_user.id)).to eq(0)
    end

    it "returns 404 without adding membership when no invitation exists" do
      group = app.groups_repo.create(name: "Friday Night", creator_id: other_user.id)

      post "/groups/#{group.id}/memberships"

      expect(last_response.status).to eq(404)
      expect(app.groups_repo.member?(group_id: group.id, user_id: default_user.id)).to be(false)
    end

    it "returns 400 when group_id is not a positive integer" do
      post "/groups/not-an-id/memberships"

      expect(last_response.status).to eq(400)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new" do
        post "/groups/1/memberships"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end
  end

  describe "DELETE /groups/:group_id/memberships/:user_id" do
    before { sign_in }

    it "allows a member to remove another member and redirects back to the members tab" do
      group = app.groups_repo.create(name: "Friday Night", creator_id: default_user.id)
      app.groups_repo.add_member(group_id: group.id, user_id: other_user.id)

      delete "/groups/#{group.id}/memberships/#{other_user.id}"

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/groups/#{group.id}/members")
      expect(app.groups_repo.member?(group_id: group.id, user_id: other_user.id)).to be(false)
    end

    it "redirects to /groups when the signed-in user leaves and deletes the group if now empty" do
      group = app.groups_repo.create(name: "Solo Group", creator_id: default_user.id)

      delete "/groups/#{group.id}/memberships/#{default_user.id}"

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/groups")
      expect(TEST_DB[:groups].where(id: group.id).first).to be_nil
    end

    it "returns 404 when the caller is not a member of the group" do
      group = app.groups_repo.create(name: "Secret Crew", creator_id: other_user.id)

      delete "/groups/#{group.id}/memberships/#{other_user.id}"

      expect(last_response.status).to eq(404)
      expect(app.groups_repo.member?(group_id: group.id, user_id: other_user.id)).to be(true)
    end

    it "returns 400 when group_id or user_id is not a positive integer" do
      delete "/groups/not-an-id/memberships/abc"

      expect(last_response.status).to eq(400)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new" do
        delete "/groups/1/memberships/1"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end
  end
end
