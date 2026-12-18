# frozen_string_literal: true

require_relative "boardgame"

module BoardgamesVoting
  module Boardgames
    class Repository
      DEFAULT_LIMIT = 50

      def initialize(db)
        @db = db
      end

      def create(bgg_id:, name:, thumbnail_url: nil, image_url: nil)
        now = Time.now.utc
        id = @db[:boardgames].insert(
          bgg_id:, name:, thumbnail_url:, image_url:, created_at: now, updated_at: now
        )
        find(id)
      end

      def find(id)
        row = @db[:boardgames].where(id:).first
        return nil unless row

        hydrate(row)
      end

      def find_by_ids(ids, limit: nil, offset: 0)
        unique_ids = Array(ids).uniq
        return [] if unique_ids.empty?

        dataset = @db[:boardgames].where(id: unique_ids).order(:name)
        dataset = dataset.limit(limit, offset) if limit
        dataset.map { |row| hydrate(row) }
      end

      def count
        @db[:boardgames].count
      end

      def find_by_bgg_id(bgg_id)
        row = @db[:boardgames].where(bgg_id:).first
        return nil unless row

        hydrate(row)
      end

      def all(limit: DEFAULT_LIMIT, offset: 0)
        @db[:boardgames].order(:name).limit(limit, offset).map { |row| hydrate(row) }
      end

      def all_ids
        @db[:boardgames].select_map(:id)
      end

      def filter_existing_bgg_ids(bgg_ids)
        return Set.new if bgg_ids.empty?

        @db[:boardgames].where(bgg_id: bgg_ids).select_map(:bgg_id).to_set
      end

      private

      def hydrate(row)
        Boardgame.new(
          id: row[:id],
          bgg_id: row[:bgg_id],
          name: row[:name],
          thumbnail_url: row[:thumbnail_url],
          image_url: row[:image_url]
        )
      end
    end
  end
end
