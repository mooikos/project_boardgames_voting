# frozen_string_literal: true

module BoardgamesVoting
  module Bgg
    GAME_BASE_URL = "https://boardgamegeek.com/boardgame"

    def self.game_url(bgg_id)
      "#{GAME_BASE_URL}/#{bgg_id}"
    end

    class Error < StandardError; end
    class ConfigurationError < Error; end
    class UnauthorizedError < Error; end
    class RateLimitError < Error; end
    class RequestError < Error; end
    class ParseError < Error; end

    Metadata = Data.define(:min_players, :max_players, :min_playtime, :max_playtime, :complexity) do
      def initialize(min_players: nil, max_players: nil, min_playtime: nil, max_playtime: nil, complexity: nil)
        super
      end
    end

    EMPTY_METADATA = Metadata.new

    SearchHit = Data.define(:bgg_id, :name, :year_published) do
      def bgg_url
        Bgg.game_url(bgg_id)
      end
    end

    GameDetails = Data.define(:bgg_id, :name, :thumbnail_url, :image_url, :metadata) do
      def initialize(metadata: EMPTY_METADATA, **attributes)
        super(**attributes, metadata:)
      end

      def bgg_url
        Bgg.game_url(bgg_id)
      end
    end
  end
end
