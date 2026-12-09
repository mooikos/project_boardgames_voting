# frozen_string_literal: true

module BoardgamesVoting
  module Boardgames
    Boardgame = Data.define(:id, :bgg_id, :name, :thumbnail_url, :image_url)
  end
end
