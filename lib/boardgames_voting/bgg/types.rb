# frozen_string_literal: true

module BoardgamesVoting
  module Bgg
    class Error < StandardError; end
    class ConfigurationError < Error; end
    class UnauthorizedError < Error; end
    class RateLimitError < Error; end
    class RequestError < Error; end
    class ParseError < Error; end

    SearchHit = Data.define(:bgg_id, :name, :year_published)
    GameDetails = Data.define(:bgg_id, :name, :thumbnail_url, :image_url)
  end
end
