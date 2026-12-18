# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Bgg::Parser do
  subject(:parser) { described_class.new }

  describe "#parse_search" do
    let(:search_xml) do
      <<~XML
        <items total="2">
          <item type="boardgame" id="120677">
            <name type="primary" value="Terra Mystica"/>
            <yearpublished value="2012"/>
          </item>
          <item type="boardgame" id="167791">
            <name type="primary" value="Terraforming Mars"/>
          </item>
        </items>
      XML
    end

    it "parses search items into SearchHit records including optional year_published" do
      expect(parser.parse_search(search_xml)).to eq(
        [
          BoardgamesVoting::Bgg::SearchHit.new(bgg_id: 120_677, name: "Terra Mystica", year_published: 2012),
          BoardgamesVoting::Bgg::SearchHit.new(bgg_id: 167_791, name: "Terraforming Mars", year_published: nil)
        ]
      )
    end

    it "returns an empty array when the search returns no items" do
      expect(parser.parse_search('<items total="0"/>')).to eq([])
    end

    it "raises ParseError on malformed XML" do
      expect { parser.parse_search("<items><item>") }.to raise_error(BoardgamesVoting::Bgg::ParseError)
    end
  end

  describe "#parse_thing and #parse_things" do
    let(:thing_xml) do
      <<~XML
        <items>
          <item type="boardgame" id="120677">
            <thumbnail>https://example.test/tm-thumb.jpg</thumbnail>
            <image>https://example.test/tm.jpg</image>
            <name type="alternate" value="Terra Mystica (DE)"/>
            <name type="primary" value="Terra Mystica"/>
            <minplayers value="2"/>
            <maxplayers value="5"/>
            <minplaytime value="60"/>
            <maxplaytime value="150"/>
            <statistics><ratings><averageweight value="3.9693"/></ratings></statistics>
          </item>
        </items>
      XML
    end

    let(:blank_images_xml) do
      <<~XML
        <items>
          <item type="boardgame" id="120677">
            <thumbnail>   </thumbnail>
            <name type="primary" value="Terra Mystica"/>
            <playingtime value="90"/>
            <statistics><ratings><averageweight value="0"/></ratings></statistics>
          </item>
        </items>
      XML
    end

    it "extracts primary name, image URLs, and gameplay metadata into a GameDetails record" do
      expected_metadata = BoardgamesVoting::Bgg::Metadata.new(
        min_players: 2, max_players: 5, min_playtime: 60, max_playtime: 150, complexity: 3.97
      )

      expect(parser.parse_thing(thing_xml)).to eq(
        BoardgamesVoting::Bgg::GameDetails.new(
          bgg_id: 120_677,
          name: "Terra Mystica",
          thumbnail_url: "https://example.test/tm-thumb.jpg",
          image_url: "https://example.test/tm.jpg",
          metadata: expected_metadata
        )
      )
    end

    it "normalizes missing/zero values to nil and falls back to playingtime" do
      expected_metadata = BoardgamesVoting::Bgg::Metadata.new(min_playtime: 90, max_playtime: 90)

      expect(parser.parse_thing(blank_images_xml)).to eq(
        BoardgamesVoting::Bgg::GameDetails.new(
          bgg_id: 120_677,
          name: "Terra Mystica",
          thumbnail_url: nil,
          image_url: nil,
          metadata: expected_metadata
        )
      )
    end

    it "parses multiple items via #parse_things" do
      batch_xml = <<~XML
        <items>
          <item type="boardgame" id="1"><name type="primary" value="Game One"/></item>
          <item type="boardgame" id="2"><name type="primary" value="Game Two"/></item>
        </items>
      XML

      expect(parser.parse_things(batch_xml).map(&:name)).to eq(["Game One", "Game Two"])
    end

    it "returns nil when no item is present" do
      expect(parser.parse_thing("<items/>")).to be_nil
    end

    it "raises ParseError on malformed XML" do
      expect { parser.parse_thing("<items><item>") }.to raise_error(BoardgamesVoting::Bgg::ParseError)
    end
  end
end
