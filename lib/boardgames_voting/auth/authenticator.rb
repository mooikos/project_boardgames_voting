# frozen_string_literal: true

require_relative "types"

module BoardgamesVoting
  module Auth
    class Authenticator
      def register(email:, password:, display_name:)
        raise NotImplementedError,
              "Auth register not implemented yet (#{email.inspect}, #{display_name.inspect}, #{password.to_s.length})"
      end

      def authenticate(email:, password:)
        raise NotImplementedError,
              "Auth authenticate not implemented yet (#{email.inspect}, #{password.to_s.length})"
      end

      def find_user(id)
        raise NotImplementedError, "Auth find_user not implemented yet (#{id.inspect})"
      end
    end
  end
end
