# frozen_string_literal: true

require_relative "../../../lib/boardgames_voting/boardgames/repository"

RSpec.describe BoardgamesVoting::Boardgames::Repository do
  subject(:repository) { described_class.new(TEST_DB) }

  let(:wingspan_bgg_id) { 266_192 }
  let(:azul_bgg_id) { 230_802 }

  describe "#create" do
    it "inserts a new boardgame and returns a Boardgame record" do
      game = repository.create(
        bgg_id: wingspan_bgg_id,
        name: "Wingspan",
        thumbnail_url: "https://example.test/thumb.jpg",
        image_url: "https://example.test/image.jpg"
      )

      expect(game).to be_a(BoardgamesVoting::Boardgames::Boardgame)
      expect(game.id).to be_a(Integer)
      expect(game.bgg_id).to eq(wingspan_bgg_id)
      expect(game.name).to eq("Wingspan")
      expect(game.thumbnail_url).to eq("https://example.test/thumb.jpg")
    end
  end

  describe "#find" do
    it "returns the matching boardgame by id" do
      created = repository.create(bgg_id: wingspan_bgg_id, name: "Wingspan")

      expect(repository.find(created.id)).to eq(created)
    end

    it "returns nil when no boardgame matches" do
      expect(repository.find(999_999)).to be_nil
    end
  end

  describe "#find_by_ids and #count" do
    it "returns matching boardgames ordered by name, handles empty input, and counts all games" do
      wingspan = repository.create(bgg_id: wingspan_bgg_id, name: "Wingspan")
      azul = repository.create(bgg_id: azul_bgg_id, name: "Azul")

      expect(repository.find_by_ids([wingspan.id, azul.id, wingspan.id])).to eq([azul, wingspan])
      expect(repository.find_by_ids([])).to eq([])
      expect(repository.count).to eq(2)
    end
  end

  describe "#find_by_bgg_id" do
    it "returns the matching boardgame by bgg_id" do
      created = repository.create(bgg_id: wingspan_bgg_id, name: "Wingspan")

      expect(repository.find_by_bgg_id(wingspan_bgg_id)).to eq(created)
    end

    it "returns nil when no boardgame matches" do
      expect(repository.find_by_bgg_id(999_999)).to be_nil
    end
  end

  describe "#all" do
    it "returns all boardgames ordered alphabetically by name" do
      wingspan = repository.create(bgg_id: wingspan_bgg_id, name: "Wingspan")
      azul = repository.create(bgg_id: azul_bgg_id, name: "Azul")

      expect(repository.all).to eq([azul, wingspan])
    end

    it "supports limit and offset pagination" do
      repository.create(bgg_id: wingspan_bgg_id, name: "Wingspan")
      azul = repository.create(bgg_id: azul_bgg_id, name: "Azul")
      brass = repository.create(bgg_id: 224_517, name: "Brass: Birmingham")

      expect(repository.all(limit: 1, offset: 0)).to eq([azul])
      expect(repository.all(limit: 1, offset: 1)).to eq([brass])
    end
  end

  describe "#all_ids" do
    it "returns all persisted boardgame IDs" do
      wingspan = repository.create(bgg_id: wingspan_bgg_id, name: "Wingspan")
      azul = repository.create(bgg_id: azul_bgg_id, name: "Azul")

      expect(repository.all_ids).to contain_exactly(wingspan.id, azul.id)
    end
  end

  describe "#filter_existing_bgg_ids" do
    it "returns only the bgg_ids that already exist in the database" do
      repository.create(bgg_id: wingspan_bgg_id, name: "Wingspan")

      expect(repository.filter_existing_bgg_ids([wingspan_bgg_id, azul_bgg_id])).to eq(Set[wingspan_bgg_id])
    end

    it "returns an empty Set when given an empty list" do
      expect(repository.filter_existing_bgg_ids([])).to eq(Set.new)
    end
  end

  describe "#update_metadata and #bgg_ids_missing_metadata" do
    it "persists and updates BGG metadata and lists games still missing metadata" do
      metadata = BoardgamesVoting::Boardgames::Metadata.new(
        min_players: 1, max_players: 5, min_playtime: 40, max_playtime: 70, complexity: 2.47
      )
      repository.create(bgg_id: wingspan_bgg_id, name: "Wingspan", metadata:)
      repository.create(bgg_id: azul_bgg_id, name: "Azul")

      expect(repository.bgg_ids_missing_metadata).to eq([azul_bgg_id])

      azul_metadata = BoardgamesVoting::Boardgames::Metadata.new(
        min_players: 2, max_players: 4, min_playtime: 30, max_playtime: 45, complexity: 1.77
      )
      repository.update_metadata(bgg_id: azul_bgg_id, metadata: azul_metadata)

      expect(repository.bgg_ids_missing_metadata).to be_empty
      expect(repository.find_by_bgg_id(azul_bgg_id)).to have_attributes(
        min_players: 2, max_players: 4, min_playtime: 30, max_playtime: 45, complexity: 1.77
      )
    end
  end
end
