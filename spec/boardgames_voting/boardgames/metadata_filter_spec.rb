# frozen_string_literal: true

require_relative "../../../lib/boardgames_voting/boardgames/boardgame"
require_relative "../../../lib/boardgames_voting/boardgames/metadata_filter"

RSpec.describe BoardgamesVoting::Boardgames::MetadataFilter do
  def build_game(name:, metadata: BoardgamesVoting::Boardgames::EMPTY_METADATA)
    BoardgamesVoting::Boardgames::Boardgame.new(
      id: 1, bgg_id: 1, name:, thumbnail_url: nil, image_url: nil, metadata:
    )
  end

  let(:wingspan) do
    build_game(
      name: "Wingspan",
      metadata: BoardgamesVoting::Boardgames::Metadata.new(
        min_players: 1, max_players: 5, min_playtime: 40, max_playtime: 70, complexity: 2.47
      )
    )
  end
  let(:terra_mystica) do
    build_game(
      name: "Terra Mystica",
      metadata: BoardgamesVoting::Boardgames::Metadata.new(
        min_players: 2, max_players: 5, min_playtime: 60, max_playtime: 150, complexity: 3.97
      )
    )
  end
  let(:undated_game) { build_game(name: "Mystery Game") }

  describe ".from_params" do
    it "parses positive numeric values and ignores blank or invalid inputs" do
      filter = described_class.from_params(
        players: "4", max_duration: "90", min_complexity: "2.0", max_complexity: "bad"
      )

      expect(filter).to eq(described_class.new(players: 4, max_duration: 90, min_complexity: 2.0, max_complexity: nil))
      expect(filter).to be_active
    end

    it "treats empty params as inactive and matches all games including missing metadata" do
      filter = described_class.from_params({})

      expect(filter).not_to be_active
      expect([wingspan, terra_mystica, undated_game].select { |game| filter.matches?(game) })
        .to eq([wingspan, terra_mystica, undated_game])
    end
  end

  describe "#matches?" do
    it "filters by player count and excludes games missing player metadata" do
      filter = described_class.new(players: 1)

      expect([wingspan, terra_mystica, undated_game].select { |game| filter.matches?(game) }).to eq([wingspan])
    end

    it "filters by maximum duration and excludes games missing playtime metadata" do
      filter = described_class.new(max_duration: 90)

      expect([wingspan, terra_mystica, undated_game].select { |game| filter.matches?(game) }).to eq([wingspan])
    end

    it "filters by complexity range and excludes games missing complexity metadata" do
      filter = described_class.new(min_complexity: 3.0, max_complexity: 4.5)

      expect([wingspan, terra_mystica, undated_game].select { |game| filter.matches?(game) }).to eq([terra_mystica])
    end
  end
end
