# frozen_string_literal: true

require "json"

RSpec.describe BoardgamesVoting::Web do
  include Rack::Test::Methods

  include_context "with sample voting app"

  describe "GET /bgg/search" do
    context "when a search query is provided" do
      let(:search_query) { "Terra" }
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
            "in_catalog" => false
          },
          {
            "bgg_id" => wingspan_hit.bgg_id,
            "name" => wingspan_hit.name,
            "year_published" => wingspan_hit.year_published,
            "in_catalog" => true
          }
        ]
      end

      it "returns matching BGG results as JSON with in_catalog status" do
        expect(bgg_client).to receive(:search).with(query: search_query).and_return([terra_hit, wingspan_hit])

        get "/bgg/search", query: search_query

        expect(last_response.status).to eq(200)
        expect(last_response.content_type).to include("application/json")
        expect(JSON.parse(last_response.body)).to eq("results" => expected_results)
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
  end
end
