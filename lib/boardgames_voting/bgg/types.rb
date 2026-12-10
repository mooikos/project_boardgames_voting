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

    SearchHit = Data.define(:bgg_id, :name, :year_published) do
      def bgg_url
        Bgg.game_url(bgg_id)
      end
    end

    GameDetails = Data.define(:bgg_id, :name, :thumbnail_url, :image_url) do
      def bgg_url
        Bgg.game_url(bgg_id)
      end
    end
  end
end
