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

  describe "#parse_thing" do
    let(:thing_xml) do
      <<~XML
        <items>
          <item type="boardgame" id="120677">
            <thumbnail>https://example.test/tm-thumb.jpg</thumbnail>
            <image>https://example.test/tm.jpg</image>
            <name type="alternate" value="Terra Mystica (DE)"/>
            <name type="primary" value="Terra Mystica"/>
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
          </item>
        </items>
      XML
    end

    it "extracts primary name and image URLs into a GameDetails record" do
      expect(parser.parse_thing(thing_xml)).to eq(
        BoardgamesVoting::Bgg::GameDetails.new(
          bgg_id: 120_677,
          name: "Terra Mystica",
          thumbnail_url: "https://example.test/tm-thumb.jpg",
          image_url: "https://example.test/tm.jpg"
        )
      )
    end

    it "normalizes missing or blank image elements to nil" do
      expect(parser.parse_thing(blank_images_xml)).to eq(
        BoardgamesVoting::Bgg::GameDetails.new(
          bgg_id: 120_677,
          name: "Terra Mystica",
          thumbnail_url: nil,
          image_url: nil
        )
      )
    end

    it "returns nil when no item is present" do
      expect(parser.parse_thing("<items/>")).to be_nil
    end

    it "raises ParseError on malformed XML" do
      expect { parser.parse_thing("<items><item>") }.to raise_error(BoardgamesVoting::Bgg::ParseError)
    end
  end
end
