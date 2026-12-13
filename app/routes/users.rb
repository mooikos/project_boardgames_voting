# frozen_string_literal: true

module BoardgamesVoting
  module Routes
    module Users
      def self.registered(app)
        app.helpers Helpers

        app.post("/users") { users_post }
        app.get("/users/new") { users_new_get }
      end

      module Helpers
        def users_new_get
          erb :"users/new"
        end

        def users_post
          user = settings.authenticator.register(**user_params)
          session[:user_id] = user.id
          redirect "/votes/new"
        rescue BoardgamesVoting::Auth::ValidationError, BoardgamesVoting::Auth::DuplicateEmailError => e
          render_user_error(e.message)
        end

        private

        def user_params
          {
            email: params[:email].to_s,
            password: params[:password].to_s,
            display_name: params[:display_name].to_s
          }
        end

        def render_user_error(message)
          status 422
          @error_message = message
          @email = params[:email].to_s
          @display_name = params[:display_name].to_s
          erb :"users/new"
        end
      end
    end
  end
end
