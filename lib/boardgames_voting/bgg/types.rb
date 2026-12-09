# frozen_string_literal: true

module BoardgamesVoting
  module Bgg
    SearchHit = Data.define(:bgg_id, :name, :year_published)
    GameDetails = Data.define(:bgg_id, :name, :thumbnail_url, :image_url)
  end
end
