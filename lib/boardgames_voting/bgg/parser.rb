# frozen_string_literal: true

require_relative "types"

module BoardgamesVoting
  module Bgg
    class Parser
      def parse_search(xml)
        raise NotImplementedError, "BGG search XML parsing not implemented yet (#{xml.bytesize} bytes)"
      end

      def parse_thing(xml)
        raise NotImplementedError, "BGG thing XML parsing not implemented yet (#{xml.bytesize} bytes)"
      end
    end
  end
end
