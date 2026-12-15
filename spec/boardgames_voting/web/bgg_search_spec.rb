# frozen_string_literal: true

require "json"

RSpec.describe BoardgamesVoting::Web do
  include Rack::Test::Methods

  include_context "with sample voting app"

  describe "GET /bgg/search" do
    before { sign_in }

    context "when signed out" do
      before { sign_out }

      it "returns 401 JSON without calling BGG" do
        expect(bgg_client).not_to receive(:search)

        get "/bgg/search", query: "Terra"

        expect(last_response.status).to eq(401)
        expect(last_response.content_type).to include("application/json")
        expect(JSON.parse(last_response.body)).to eq("error" => "Authentication required.")
      end
    end

    context "when a search query is provided" do
      let(:search_query) { "Terra" }
      let(:bgg_base_url) { "https://boardgamegeek.com/boardgame" }
      let(:terra_hit) do
        BoardgamesVoting::Bgg::SearchHit.new(bgg_id: 120_677, name: "Terra Mystica", year_published: 2012)
      end
      let(:wingspan_hit) do
        BoardgamesVoting::Bgg::SearchHit.new(bgg_id: wingspan.bgg_id, name: wingspan.name, year_published: 2019)
      end
      let(:expected_results) do
        [
          {
            "bgg_id" => terra_hit.bgg_id,
            "name" => terra_hit.name,
            "year_published" => terra_hit.year_published,
            "bgg_url" => "#{bgg_base_url}/#{terra_hit.bgg_id}",
            "in_catalog" => false
          },
          {
            "bgg_id" => wingspan_hit.bgg_id,
            "name" => wingspan_hit.name,
            "year_published" => wingspan_hit.year_published,
            "bgg_url" => "#{bgg_base_url}/#{wingspan_hit.bgg_id}",
            "in_catalog" => true
          }
        ]
      end

      it "returns matching BGG results as JSON with in_catalog status" do
        expect(bgg_client).to receive(:search)
          .with(query: search_query, exclude_expansions: true)
          .and_return([terra_hit, wingspan_hit])

        get "/bgg/search", query: search_query

        expect(last_response.status).to eq(200)
        expect(last_response.content_type).to include("application/json")
        expect(JSON.parse(last_response.body)).to eq("results" => expected_results)
      end

      it "forwards exclude_expansions=false to the BGG client" do
        expect(bgg_client).to receive(:search)
          .with(query: search_query, exclude_expansions: false)
          .and_return([terra_hit])

        get "/bgg/search", query: search_query, exclude_expansions: "false"

        expect(last_response.status).to eq(200)
        expect(JSON.parse(last_response.body)["results"].map { |row| row["bgg_id"] }).to eq([terra_hit.bgg_id])
      end
    end

    context "when release year filters are provided" do
      let(:classic_hit) { BoardgamesVoting::Bgg::SearchHit.new(bgg_id: 13, name: "Catan", year_published: 1995) }
      let(:modern_hit) { BoardgamesVoting::Bgg::SearchHit.new(bgg_id: 120_677, name: "Terra Mystica", year_published: 2012) }
      let(:recent_hit) { BoardgamesVoting::Bgg::SearchHit.new(bgg_id: 366_013, name: "Heat", year_published: 2022) }
      let(:undated_hit) { BoardgamesVoting::Bgg::SearchHit.new(bgg_id: 999_999, name: "Prototype", year_published: nil) }

      it "filters hits by min_year and max_year and excludes undated hits" do
        expect(bgg_client).to receive(:search)
          .with(query: "Game", exclude_expansions: true)
          .and_return([classic_hit, modern_hit, recent_hit, undated_hit])

        get "/bgg/search", query: "Game", min_year: "2000", max_year: "2020"

        expect(last_response.status).to eq(200)
        expect(JSON.parse(last_response.body)["results"].map { |row| row["bgg_id"] }).to eq([modern_hit.bgg_id])
      end

      it "returns all hits including undated ones when both year bounds are blank" do
        expect(bgg_client).to receive(:search)
          .with(query: "Game", exclude_expansions: true)
          .and_return([classic_hit, undated_hit])

        get "/bgg/search", query: "Game", min_year: "", max_year: ""

        expect(last_response.status).to eq(200)
        expect(JSON.parse(last_response.body)["results"].map { |row| row["bgg_id"] })
          .to eq([classic_hit.bgg_id, undated_hit.bgg_id])
      end

      it "returns 400 JSON without calling BGG when a year filter is not numeric" do
        expect(bgg_client).not_to receive(:search)

        get "/bgg/search", query: "Game", min_year: "two-thousand"

        expect(last_response.status).to eq(400)
        expect(JSON.parse(last_response.body)).to eq("error" => "Invalid minimum release year.")
      end

      it "returns 400 JSON without calling BGG when min_year is greater than max_year" do
        expect(bgg_client).not_to receive(:search)

        get "/bgg/search", query: "Game", min_year: "2024", max_year: "2000"

        expect(last_response.status).to eq(400)
        expect(JSON.parse(last_response.body))
          .to eq("error" => "Minimum release year cannot be greater than maximum release year.")
      end
    end

    context "when BoardGameGeek is unavailable" do
      it "returns 502 with a JSON error payload" do
        expect(bgg_client).to receive(:search).with(query: "Terra", exclude_expansions: true)
          .and_raise(BoardgamesVoting::Bgg::RateLimitError, "HTTP 429")

        get "/bgg/search", query: "Terra"

        expect(last_response.status).to eq(502)
        expect(last_response.content_type).to include("application/json")
        expect(JSON.parse(last_response.body)).to eq("error" => "BoardGameGeek is temporarily unavailable.")
      end
    end

    context "when the query is blank" do
      it "returns an empty JSON result list without calling BGG" do
        expect(bgg_client).not_to receive(:search)

        get "/bgg/search", query: "   "

        expect(last_response.status).to eq(200)
        expect(last_response.content_type).to include("application/json")
        expect(JSON.parse(last_response.body)).to eq("results" => [])
      end
    end

    context "when a user exceeds the per-user search rate limit" do
      before { app.set(:bgg_rate_limiter, BoardgamesVoting::Bgg::RateLimiter.new(max_requests: 1, window_seconds: 60)) }

      it "returns 429 JSON with Retry-After without calling BGG" do
        expect(bgg_client).to receive(:search).with(query: "Terra", exclude_expansions: true).once.and_return([])

        get "/bgg/search", query: "Terra"
        get "/bgg/search", query: "Terra"

        expect(last_response.status).to eq(429)
        expect(last_response.headers["Retry-After"].to_i).to be >= 1
        expect(JSON.parse(last_response.body))
          .to eq("error" => "Too many searches right now. Please wait a moment and try again.")
      end

      it "still allows a different signed-in user to search" do
        other = app.authenticator.register(
          email: "other@example.test", password: default_user_password, display_name: "Other"
        )
        expect(bgg_client).to receive(:search).with(query: "Terra", exclude_expansions: true).twice.and_return([])

        get "/bgg/search", query: "Terra"
        sign_in(other)
        get "/bgg/search", query: "Terra"

        expect(last_response.status).to eq(200)
      end
    end
  end
end
