# frozen_string_literal: true

require_relative "../bgg/types"

module BoardgamesVoting
  module Boardgames
    Metadata = Bgg::Metadata
    EMPTY_METADATA = Bgg::EMPTY_METADATA

    Boardgame = Data.define(:id, :bgg_id, :name, :thumbnail_url, :image_url, :metadata) do
      def initialize(metadata: EMPTY_METADATA, **attributes)
        super(**attributes, metadata:)
      end

      def bgg_url
        Bgg.game_url(bgg_id)
      end

      def min_players
        metadata.min_players
      end

      def max_players
        metadata.max_players
      end

      def min_playtime
        metadata.min_playtime
      end

      def max_playtime
        metadata.max_playtime
      end

      def complexity
        metadata.complexity
      end
    end
  end
end
