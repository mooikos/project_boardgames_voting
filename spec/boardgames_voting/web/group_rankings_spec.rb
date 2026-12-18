# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Web do
  include Rack::Test::Methods

  include_context "with sample voting app"

  let(:bob) do
    app.authenticator.register(email: "bob@example.test", password: default_user_password, display_name: "Bob")
  end

  describe "GET /groups/:group_id/rankings" do
    before { sign_in }

    it "renders normalized group rankings while keeping games marked unplayed by a member visible" do
      brass = boardgames_repo.create(bgg_id: 224_517, name: "Brass: Birmingham")
      group = app.groups_repo.create(name: "Friday Night", creator_id: default_user.id)
      app.groups_repo.add_member(group_id: group.id, user_id: bob.id)

      record_vote(wingspan, azul, outcome: :left)
      record_vote(wingspan, brass, outcome: :left)
      record_vote(azul, brass, outcome: :left, voter: bob)
      app.users_unplayed_repo.mark(user_id: bob.id, boardgame_id: wingspan.id)

      get "/groups/#{group.id}/rankings"

      expect(last_response.status).to eq(200)
      expect(last_response.body.index("Azul")).to be < last_response.body.index("Wingspan")
      expect(last_response.body).to include("Friday Night — Combined Rankings", "1 of 2 members compared")
      expect(last_response.body).to include("1 hasn't played", "score: 1")
    end

    it "returns 404 when the signed-in user is not a member of the group" do
      group = app.groups_repo.create(name: "Secret Crew", creator_id: bob.id)

      get "/groups/#{group.id}/rankings"

      expect(last_response.status).to eq(404)
    end

    it "returns 400 when the group ID is not a positive integer" do
      get "/groups/not-an-id/rankings"

      expect(last_response.status).to eq(400)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new" do
        get "/groups/1/rankings"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end
  end
end
