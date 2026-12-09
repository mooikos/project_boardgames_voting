# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Web do
  include Rack::Test::Methods

  include_context "with sample voting app"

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

    context "when a pair has already been compared" do
      let(:games) { [wingspan, azul, brass] }
      let(:votes) do
        [
          PairwiseVoting::Vote.new(
            matchup: PairwiseVoting::Matchup.new(left_id: azul[:id], right_id: wingspan[:id]),
            outcome: :left
          )
        ]
      end

      it "displays an uncompared pair instead of repeating the compared pair" do
        get "/vote"

        expect(last_response.status).to eq(200)
        expect(last_response.body).to include(brass[:name])
      end
    end

    context "when all pairs have been compared" do
      let(:votes) do
        [
          PairwiseVoting::Vote.new(
            matchup: PairwiseVoting::Matchup.new(left_id: wingspan[:id], right_id: azul[:id]),
            outcome: :left
          )
        ]
      end

      it "displays a completion message" do
        get "/vote"

        expect(last_response.status).to eq(200)
        expect(last_response.body).to include("All pairs compared!")
      end
    end
  end

  describe "POST /vote" do
    it "records the preferred game" do
      post "/vote", left_id: wingspan[:id], right_id: azul[:id], direction: "left"

      expected_vote = PairwiseVoting::Vote.new(
        matchup: PairwiseVoting::Matchup.new(left_id: wingspan[:id], right_id: azul[:id]),
        outcome: :left
      )
      expect(votes).to eq([expected_vote])
    end

    it "redirects back to /vote" do
      post "/vote", left_id: wingspan[:id], right_id: azul[:id], direction: "left"

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with("/vote")
    end
  end

  describe "GET /rankings" do
    let(:votes) do
      [
        PairwiseVoting::Vote.new(
          matchup: PairwiseVoting::Matchup.new(left_id: wingspan[:id], right_id: azul[:id]),
          outcome: :left
        )
      ]
    end

    it "orders the preferred game ahead of the other" do
      get "/rankings"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("score: 1")
      expect(last_response.body).to include("1 comparison(s)")
      expect(last_response.body.index(wingspan[:name])).to be < last_response.body.index(azul[:name])
    end
  end
end
