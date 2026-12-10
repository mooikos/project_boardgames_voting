# frozen_string_literal: true

require_relative "../bgg/types"

module BoardgamesVoting
  module Boardgames
    Boardgame = Data.define(:id, :bgg_id, :name, :thumbnail_url, :image_url) do
      def bgg_url
        Bgg.game_url(bgg_id)
      end
    end
  end
end
