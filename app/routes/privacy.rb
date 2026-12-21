# frozen_string_literal: true

module BoardgamesVoting
  module Routes
    module Privacy
      def self.registered(app)
        app.helpers Helpers

        app.get("/privacy") { privacy_get }
      end

      module Helpers
        def privacy_get
          @operator = BoardgamesVoting::OperatorInfo.from_env
          erb :privacy
        end
      end
    end
  end
end
