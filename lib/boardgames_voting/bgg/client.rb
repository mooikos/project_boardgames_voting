# frozen_string_literal: true

require_relative "types"

module BoardgamesVoting
  module Bgg
    class Client
      def search(query:)
        raise NotImplementedError, "BGG search not implemented yet (query: #{query.inspect})"
      end

      def fetch_game(bgg_id:)
        raise NotImplementedError, "BGG fetch_game not implemented yet (bgg_id: #{bgg_id.inspect})"
      end
    end
  end
end
