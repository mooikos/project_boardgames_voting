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

  def seed_friday_group_votes(brass)
    record_vote(wingspan, azul, outcome: :left)
    record_vote(wingspan, brass, outcome: :left)
    record_vote(azul, brass, outcome: :left, voter: bob)
  end

  def mark_owned(user, boardgame)
    app.users_owned_repo.mark(user_id: user.id, boardgame_id: boardgame.id)
  end

  def mark_unplayed(user, boardgame)
    app.users_unplayed_repo.mark(user_id: user.id, boardgame_id: boardgame.id)
  end

  def setup_weighted_friday_group
    brass = boardgames_repo.create(bgg_id: 224_517, name: "Brass: Birmingham")
    group = create_friday_group_with_bob
    seed_friday_group_votes(brass)
    mark_unplayed(bob, wingspan)
    mark_owned(default_user, wingspan)
    mark_owned(bob, azul)
    group
  end

  describe "GET /groups/:group_id/recommender" do
    before { sign_in }

    it "defaults owned-only to ON with a reminder callout and shows owned recommended games" do
      group = setup_weighted_friday_group

      get "/groups/#{group.id}/recommender"

      expect(last_response.status).to eq(200)
      expect(last_response.body.index("Azul")).to be < last_response.body.index("Wingspan")
      expect(last_response.body).to include(
        "Friday Night", 'aria-current="page">Recommender</a>', "Showing only games owned"
      )
      expect(last_response.body).to include("1 of 2 participants compared", "1 hasn't played", "score: 1")
      expect(last_response.body).not_to include("Brass: Birmingham")
    end

    it "scores only selected participants and allows turning owned-only off with metadata filters" do
      group = create_friday_group_with_bob
      record_vote(wingspan, azul, outcome: :left)
      record_vote(azul, wingspan, outcome: :left, voter: bob)
      boardgames_repo.update_metadata(
        bgg_id: wingspan.bgg_id,
        metadata: BoardgamesVoting::Bgg::Metadata.new(min_players: 1, max_players: 5, max_playtime: 70, complexity: 2.5)
      )
      boardgames_repo.update_metadata(
        bgg_id: azul.bgg_id,
        metadata: BoardgamesVoting::Bgg::Metadata.new(min_players: 2, max_players: 4, max_playtime: 45, complexity: 1.8)
      )

      get "/groups/#{group.id}/recommender", participant_ids: [default_user.id.to_s], owned_only: "0", players: "5"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include(wingspan.name, "1 of 1 participants compared", "1–5 players")
      expect(last_response.body).not_to include(azul.name, "Showing only games owned")
    end

    it "applies configurable preference and unplayed scoring weights from query params" do
      group = setup_weighted_friday_group

      get "/groups/#{group.id}/recommender", unplayed_weight: "0.5"
      expect(last_response.status).to eq(200)
      expect(last_response.body.index(wingspan.name)).to be < last_response.body.index(azul.name)
      expect(last_response.body).to include("score: 1.5", "Custom")

      get "/groups/#{group.id}/recommender", unplayed_weight: "-0.5"
      expect(last_response.body).to include("score: 0.5")
    end

    it "applies vote_boost_weight to reward participants with more total comparisons" do
      group = setup_weighted_friday_group

      get "/groups/#{group.id}/recommender", vote_boost_weight: "1.0"

      expect(last_response.status).to eq(200)
      expect(last_response.body.index(wingspan.name)).to be < last_response.body.index(azul.name)
      expect(last_response.body).to include("score: 1.48", "Custom")
    end

    it "cools down recently played games by default and respects play_recency_weight=0" do
      group = setup_weighted_friday_group
      app.group_plays_repo.record(
        BoardgamesVoting::GroupPlays::NewPlay.new(
          group_id: group.id, boardgame_id: azul.id, played_on: Date.today,
          participant_ids: [default_user.id, bob.id], recorded_by_user_id: default_user.id
        )
      )

      get "/groups/#{group.id}/recommender"
      expect(last_response.body.index(wingspan.name)).to be < last_response.body.index(azul.name)
      expect(last_response.body).to include("Last played today", "score: 0.5")

      get "/groups/#{group.id}/recommender", play_recency_weight: "0"
      expect(last_response.body.index(azul.name)).to be < last_response.body.index(wingspan.name)
      expect(last_response.body).to include("Custom")
    end

    it "uses the highest expanded_max_players among selected owners for player filtering" do
      group = setup_weighted_friday_group
      boardgames_repo.update_metadata(
        bgg_id: wingspan.bgg_id,
        metadata: BoardgamesVoting::Bgg::Metadata.new(min_players: 1, max_players: 5)
      )
      app.users_owned_repo.update_expanded_max_players(
        user_id: default_user.id, boardgame_id: wingspan.id, expanded_max_players: 7
      )

      get "/groups/#{group.id}/recommender", players: "7"
      expect(last_response.body).to include(wingspan.name, "1–7 players (w/ expansion)")

      get "/groups/#{group.id}/recommender", participant_ids: [bob.id.to_s], owned_only: "0", players: "7"
      expect(last_response.body).not_to include("1–7 players (w/ expansion)")
    end

    it "returns 404 when the signed-in user is not a member of the group" do
      group = app.groups_repo.create(name: "Secret Crew", creator_id: bob.id)

      get "/groups/#{group.id}/recommender"

      expect(last_response.status).to eq(404)
    end

    it "returns 400 when the group ID is not a positive integer" do
      get "/groups/not-an-id/recommender"

      expect(last_response.status).to eq(400)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new" do
        get "/groups/1/recommender"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end
  end

  describe "GET /groups/:group_id/recommender/guide" do
    before { sign_in }

    it "renders the scoring guide and interactive 4-player, 6-game sandbox for group members" do
      group = create_friday_group_with_bob

      get "/groups/#{group.id}/recommender/guide"

      ranked_html = last_response.body.split('<ol class="item-list">', 2).last
      expect(last_response.status).to eq(200)
      expect(last_response.body).to include(
        "How Recommendations Are Scored",
        "href=\"/groups/#{group.id}/recommender\"",
        "Active baseline (<code>min_comparisons</code>): <strong>2</strong>"
      )
      expect(ranked_html.index("Harbor Traders")).to be < ranked_html.index("Meadows &amp; Mills")
    end

    it "updates sandbox rankings and min_comparisons from query parameters" do
      group = create_friday_group_with_bob

      get "/groups/#{group.id}/recommender/guide", play_recency_weight: "0", participant_ids: %w[1 2 3]

      ranked_html = last_response.body.split('<ol class="item-list">', 2).last
      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Active baseline (<code>min_comparisons</code>): <strong>4</strong>")
      expect(ranked_html.index("Meadows &amp; Mills")).to be < ranked_html.index("Harbor Traders")
    end

    it "returns 404 for non-members and 400 for invalid group IDs" do
      other_group = app.groups_repo.create(name: "Secret Crew", creator_id: bob.id)

      get "/groups/#{other_group.id}/recommender/guide"
      expect(last_response.status).to eq(404)

      get "/groups/not-an-id/recommender/guide"
      expect(last_response.status).to eq(400)
    end

    context "when signed out" do
      before { sign_out }

      it "redirects to /sessions/new" do
        get "/groups/1/recommender/guide"

        expect(last_response).to be_redirect
        expect(last_response.location).to end_with("/sessions/new")
      end
    end
  end
end
