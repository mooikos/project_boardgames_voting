# frozen_string_literal: true

require "rack/protection"

module BoardgamesVoting
  module Security
    # Extends Rack::Protection::AuthenticityToken so state-changing submissions
    # from expired/signed-out tabs redirect cleanly to /sessions/new instead of
    # stranding players on a raw 403 Forbidden page, while keeping strict 403
    # rejection for any invalid CSRF token sent on a signed-in session.
    class CsrfProtection < Rack::Protection::AuthenticityToken
      EXPIRED_SESSION_MESSAGE = "Your session expired. Please log in again."

      default_options reaction: :deny

      def deny(env)
        rack_session = env["rack.session"]
        return super if rack_session && rack_session[:user_id]

        rack_session[:session_notice] = EXPIRED_SESSION_MESSAGE if rack_session
        [302, { "location" => "/sessions/new", "content-type" => "text/plain" }, []]
      end
    end
  end
end
