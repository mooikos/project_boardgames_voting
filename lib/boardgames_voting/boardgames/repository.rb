# frozen_string_literal: true

require_relative "boardgame"

module BoardgamesVoting
  module Boardgames
    class Repository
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

      def all
        @db[:boardgames].order(:name).map { |row| hydrate(row) }
      end

      def all_ids
        @db[:boardgames].select_map(:id)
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
