# frozen_string_literal: true

module BoardgamesVoting
  module Routes
    module Legal
      def self.registered(app)
        app.helpers Helpers

        app.get("/legal") { legal_get }
      end

      module Helpers
        def legal_get
          @operator = BoardgamesVoting::OperatorInfo.from_env
          erb :legal
        end
      end
    end
  end
end
