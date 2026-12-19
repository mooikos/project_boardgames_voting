# frozen_string_literal: true

require_relative "../bgg/types"

module BoardgamesVoting
  module Boardgames
    Metadata = Bgg::Metadata
    EMPTY_METADATA = Bgg::EMPTY_METADATA

    Boardgame = Data.define(:id, :bgg_id, :name, :thumbnail_url, :image_url, :metadata, :expanded_players) do
      def initialize(metadata: EMPTY_METADATA, expanded_players: false, **attributes)
        super(**attributes, metadata:, expanded_players:)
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

      def with_expanded_max_players(override_max)
        return self unless override_max&.positive?
        return self if max_players && override_max <= max_players

        with(metadata: metadata.with(max_players: override_max), expanded_players: true)
      end
    end
  end
end
