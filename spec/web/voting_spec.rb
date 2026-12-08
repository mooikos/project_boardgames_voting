# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Web do
  include Rack::Test::Methods

  subject(:app) do
    catalog = games
    recorded_votes = votes

    Class.new(described_class) do
      set :environment, :test
      set :raise_errors, true
      set :show_exceptions, false
      set :protection, false
      set :games, catalog
      set :votes, recorded_votes
    end
  end

  let(:wingspan) { { id: 1, name: "Wingspan" } }
  let(:azul) { { id: 2, name: "Azul" } }
  let(:games) { [wingspan, azul] }
  let(:votes) { [] }

  describe "GET /" do
    it "redirects to /vote" do
      get "/"

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/vote")
    end
  end

  describe "GET /vote" do
    it "displays two boardgames to compare" do
      get "/vote"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Which would you rather play?")
      expect(last_response.body).to include(wingspan[:name])
      expect(last_response.body).to include(azul[:name])
    end
  end

  describe "POST /vote" do
    it "records the preferred game" do
      post "/vote", left_id: wingspan[:id], right_id: azul[:id], direction: "left"

      expect(votes).to eq([{ winner_id: wingspan[:id], loser_id: azul[:id] }])
    end

    it "redirects back to /vote" do
      post "/vote", left_id: wingspan[:id], right_id: azul[:id], direction: "left"

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/vote")
    end
  end

  describe "GET /rankings" do
    let(:votes) { [{ winner_id: wingspan[:id], loser_id: azul[:id] }] }

    it "orders the preferred game ahead of the other" do
      get "/rankings"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("score: 1")
      expect(last_response.body).to include("1 comparison(s)")
      expect(last_response.body.index(wingspan[:name])).to be < last_response.body.index(azul[:name])
    end
  end
end
