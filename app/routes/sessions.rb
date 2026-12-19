# frozen_string_literal: true

require "json"

module BoardgamesVoting
  module Routes
    module Sessions
      def self.registered(app)
        app.helpers Helpers

        app.post("/sessions") { sessions_post }
        app.delete("/sessions") { sessions_delete }

        app.get("/sessions/new") { sessions_new_get }
      end

      module Helpers
        def current_user
          return @current_user if defined?(@current_user)

          @current_user = load_session_user
        end

        def require_login!(json: false)
          return if current_user

          if json
            content_type :json
            halt 401, JSON.generate(error: "Authentication required.")
          else
            redirect "/sessions/new"
          end
        end

        def sessions_new_get
          @notice_message = session.delete(:session_notice)
          erb :"sessions/new"
        end

        def sessions_post
          user = settings.authenticator.authenticate(
            email: params[:email].to_s,
            password: params[:password].to_s
          )
          session[:user_id] = user.id
          redirect "/votes/new"
        rescue BoardgamesVoting::Auth::InvalidCredentialsError => e
          render_session_error(e.message)
        end

        def sessions_delete
          session.clear
          redirect "/sessions/new"
        end

        private

        def load_session_user
          user_id = session[:user_id]
          return nil unless user_id

          settings.authenticator.find_user(user_id)
        end

        def render_session_error(message)
          status 401
          @error_message = message
          @email = params[:email].to_s
          erb :"sessions/new"
        end
      end
    end
  end
end
