# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Bgg::Client do
  subject(:client) { described_class.new(api_token:, parser:, sleeper: method(:record_sleep)) }

  let(:api_token) { "test-bgg-token" }
  let(:parser) { instance_double(BoardgamesVoting::Bgg::Parser) }
  let(:sleep_calls) { [] }

  def record_sleep(seconds)
    sleep_calls << seconds
  end

  def expected_headers
    {
      "Authorization" => "Bearer #{api_token}",
      "User-Agent" => described_class::USER_AGENT
    }
  end

  def sample_hit
    BoardgamesVoting::Bgg::SearchHit.new(bgg_id: 120_677, name: "Terra Mystica", year_published: 2012)
  end

  def sample_expansion_hit
    BoardgamesVoting::Bgg::SearchHit.new(bgg_id: 161_533, name: "Terra Mystica: Fire & Ice", year_published: 2014)
  end

  def sample_details
    BoardgamesVoting::Bgg::GameDetails.new(
      bgg_id: 120_677,
      name: "Terra Mystica",
      thumbnail_url: "https://example.test/tm-thumb.jpg",
      image_url: "https://example.test/tm.jpg"
    )
  end

  describe "#search" do
    let(:search_url) { "https://boardgamegeek.com/xmlapi2/search?query=Terra+Mystica&type=boardgame" }
    let(:xml_body) { "<items><item id=\"120677\"/><item id=\"161533\"/></items>" }

    it "excludes boardgame expansions by default" do
      base_hit = sample_hit
      expansion_hit = sample_expansion_hit
      expansions_url = "https://boardgamegeek.com/xmlapi2/search?query=Terra+Mystica&type=boardgameexpansion"
      expansions_xml = "<items><item id=\"161533\"/></items>"

      stub_request(:get, search_url).with(headers: expected_headers).to_return(status: 200, body: xml_body)
      stub_request(:get, expansions_url).with(headers: expected_headers).to_return(status: 200, body: expansions_xml)
      expect(parser).to receive(:parse_search).with(xml_body).and_return([base_hit, expansion_hit])
      expect(parser).to receive(:parse_search).with(expansions_xml).and_return([expansion_hit])

      expect(client.search(query: "Terra Mystica")).to eq([base_hit])
    end

    it "skips the expansion lookup when exclude_expansions is false" do
      base_hit = sample_hit
      expansion_hit = sample_expansion_hit
      stub_request(:get, search_url).with(headers: expected_headers).to_return(status: 200, body: xml_body)
      expect(parser).to receive(:parse_search).with(xml_body).and_return([base_hit, expansion_hit])

      expect(client.search(query: "Terra Mystica", exclude_expansions: false)).to eq([base_hit, expansion_hit])
    end

    it "skips the expansion lookup when the base search returns no hits" do
      stub_request(:get, search_url).with(headers: expected_headers).to_return(status: 200, body: "<items/>")
      expect(parser).to receive(:parse_search).with("<items/>").and_return([])

      expect(client.search(query: "Terra Mystica")).to eq([])
    end

    context "when api_token is missing or blank" do
      let(:api_token) { "   " }

      it "raises ConfigurationError without making an HTTP request" do
        expect { client.search(query: "Terra Mystica") }.to raise_error(BoardgamesVoting::Bgg::ConfigurationError)
      end
    end
  end

  describe "#fetch_game" do
    let(:thing_url) { "https://boardgamegeek.com/xmlapi2/thing?id=120677&type=boardgame&stats=1" }
    let(:xml_body) { "<items><item id=\"120677\"/></items>" }

    it "requests the BGG thing endpoint with Bearer auth and delegates parsing" do
      details = sample_details
      stub_request(:get, thing_url).with(headers: expected_headers).to_return(status: 200, body: xml_body)
      expect(parser).to receive(:parse_thing).with(xml_body).and_return(details)

      expect(client.fetch_game(bgg_id: 120_677)).to eq(details)
    end

    context "when BGG queues the request with HTTP 202" do
      it "retries after sleeping and returns parsed details once HTTP 200 arrives" do
        details = sample_details
        stub_request(:get, thing_url).with(headers: expected_headers)
          .to_return({ status: 202, body: "" }, { status: 200, body: xml_body })
        expect(parser).to receive(:parse_thing).with(xml_body).and_return(details)

        expect(client.fetch_game(bgg_id: 120_677)).to eq(details)
        expect(sleep_calls.size).to eq(1)
      end

      it "raises RequestError when HTTP 202 persists past max retries" do
        stub_request(:get, thing_url).with(headers: expected_headers).to_return(status: 202, body: "")

        expect { client.fetch_game(bgg_id: 120_677) }.to raise_error(BoardgamesVoting::Bgg::RequestError)
      end
    end

    context "when BGG responds with HTTP 401" do
      it "raises UnauthorizedError" do
        stub_request(:get, thing_url).with(headers: expected_headers).to_return(status: 401, body: "")

        expect { client.fetch_game(bgg_id: 120_677) }.to raise_error(BoardgamesVoting::Bgg::UnauthorizedError)
      end
    end

    context "when BGG responds with HTTP 429" do
      it "raises RateLimitError" do
        stub_request(:get, thing_url).with(headers: expected_headers).to_return(status: 429, body: "")

        expect { client.fetch_game(bgg_id: 120_677) }.to raise_error(BoardgamesVoting::Bgg::RateLimitError)
      end
    end

    context "when BGG responds with HTTP 500 or a network error occurs" do
      it "raises RequestError on HTTP 500" do
        stub_request(:get, thing_url).with(headers: expected_headers).to_return(status: 500, body: "")

        expect { client.fetch_game(bgg_id: 120_677) }.to raise_error(BoardgamesVoting::Bgg::RequestError)
      end

      it "raises RequestError on timeout" do
        stub_request(:get, thing_url).with(headers: expected_headers).to_timeout

        expect { client.fetch_game(bgg_id: 120_677) }.to raise_error(BoardgamesVoting::Bgg::RequestError)
      end
    end
  end

  describe "#fetch_games" do
    it "batches BGG thing requests with stats=1 and sleeps politely between batches" do
      first_url = "https://boardgamegeek.com/xmlapi2/thing?id=1%2C2&type=boardgame&stats=1"
      second_url = "https://boardgamegeek.com/xmlapi2/thing?id=3&type=boardgame&stats=1"
      stub_request(:get, first_url).with(headers: expected_headers).to_return(status: 200, body: "<items/>")
      stub_request(:get, second_url).with(headers: expected_headers).to_return(status: 200, body: "<items/>")
      expect(parser).to receive(:parse_things).with("<items/>").twice.and_return([sample_details])

      expect(client.fetch_games(bgg_ids: [1, 2, 3], batch_size: 2)).to eq([sample_details, sample_details])
      expect(sleep_calls.size).to eq(1)
    end

    it "returns an empty array without calling BGG when given no IDs" do
      expect(client.fetch_games(bgg_ids: [])).to eq([])
    end
  end
end
