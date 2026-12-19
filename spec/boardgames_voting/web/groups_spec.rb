# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Web do
  include Rack::Test::Methods

  include_context "with sample voting app"

  let(:bob) do
    app.authenticator.register(email: "bob@example.test", password: default_user_password, display_name: "Bob")
  end

  describe "GET /groups" do
    before { sign_in }

    it "lists the signed-in user's groups and pending incoming invitation count" do
      app.groups_repo.create(name: "Friday Night", creator_id: default_user.id)
      other_group = app.groups_repo.create(name: "Sunday Crew", creator_id: bob.id)
      app.group_invitations_repo.invite(
        group_id: other_group.id,
        inviter_id: bob.id,
        invitee_id: default_user.id
      )

      get "/groups"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Game Groups")
      expect(last_response.body).to include("Friday Night")
      expect(last_response.body).not_to include("Sunday Crew")
      expect(last_response.body).to include("Pending invitations (1)", 'class="nav-badge"')
    end

    it "shows a navbar invitation badge on other pages only when pending invitations exist" do
      other_group = app.groups_repo.create(name: "Sunday Crew", creator_id: bob.id)

      get "/boardgames"
      expect(last_response.body).not_to include('class="nav-badge"')

      app.group_invitations_repo.invite(group_id: other_group.id, inviter_id: bob.id, invitee_id: default_user.id)

      get "/boardgames"
      expect(last_response.body).to include(
        '<span class="nav-badge" aria-label="1 pending group invitation(s)">1</span>'
      )
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new" do
        get "/groups"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end
  end

  describe "GET /groups/new and POST /groups" do
    before { sign_in }

    it "renders the group creation form" do
      get "/groups/new"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Create a Group")
    end

    it "creates a group, adds the creator, and redirects to the group page" do
      post "/groups", name: "  Friday Night  "

      group = app.groups_repo.for_user(default_user.id).first
      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/groups/#{group.id}")
      expect(group.name).to eq("Friday Night")
    end

    it "returns 422 when the group name is blank" do
      post "/groups", name: "   "

      expect(last_response.status).to eq(422)
      expect(last_response.body).to include("Group name cannot be blank.")
    end
  end

  describe "GET /groups/:id" do
    before { sign_in }

    it "renders group members and links to the game recommender and invitations" do
      group = app.groups_repo.create(name: "Friday Night", creator_id: default_user.id)
      app.groups_repo.add_member(group_id: group.id, user_id: bob.id)

      get "/groups/#{group.id}"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Friday Night", "Members (2)", "Bob")
      expect(last_response.body).to include(
        "href=\"/groups/#{group.id}/recommender\"",
        "href=\"/groups/#{group.id}/invitations\"",
        "href=\"/groups/#{group.id}/edit\""
      )
    end

    it "returns 404 when the signed-in user is not a member of the group" do
      group = app.groups_repo.create(name: "Secret Crew", creator_id: bob.id)

      get "/groups/#{group.id}"

      expect(last_response.status).to eq(404)
    end

    it "returns 400 when the group ID is not a positive integer" do
      get "/groups/not-an-id"

      expect(last_response.status).to eq(400)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new" do
        get "/groups/1"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end
  end

  describe "GET /groups/:id/edit and PATCH /groups/:id" do
    before { sign_in }

    it "renders the edit form and lets any member rename the group" do
      group = app.groups_repo.create(name: "Friday Night", creator_id: bob.id)
      app.groups_repo.add_member(group_id: group.id, user_id: default_user.id)

      get "/groups/#{group.id}/edit"
      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Edit Group", "Friday Night")

      patch "/groups/#{group.id}", name: "  Saturday Strategy  "
      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/groups/#{group.id}")
      expect(app.groups_repo.find_for_member(group_id: group.id, user_id: default_user.id).name)
        .to eq("Saturday Strategy")
    end

    it "returns 422 when renaming to a blank name" do
      group = app.groups_repo.create(name: "Friday Night", creator_id: default_user.id)

      patch "/groups/#{group.id}", name: "   "

      expect(last_response.status).to eq(422)
      expect(last_response.body).to include("Group name cannot be blank.")
    end

    it "returns 404 when a non-member requests edit or patch" do
      group = app.groups_repo.create(name: "Secret Crew", creator_id: bob.id)

      get "/groups/#{group.id}/edit"
      expect(last_response.status).to eq(404)

      patch "/groups/#{group.id}", name: "Hijacked"
      expect(last_response.status).to eq(404)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new" do
        get "/groups/1/edit"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end
  end
end
