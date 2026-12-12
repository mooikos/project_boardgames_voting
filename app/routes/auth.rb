# frozen_string_literal: true

module BoardgamesVoting
  module Routes
    module Auth
      def self.registered(app)
        app.helpers Helpers

        app.get("/signup") { signup_get }
        app.post("/signup") { signup_post }
        app.get("/login") { login_get }
        app.post("/login") { login_post }
        app.post("/logout") { logout_post }
      end

      module Helpers
        def signup_get
          erb :"auth/signup"
        end

        def signup_post
          user = settings.authenticator.register(**signup_params)
          session[:user_id] = user.id
          redirect "/vote"
        rescue BoardgamesVoting::Auth::ValidationError, BoardgamesVoting::Auth::DuplicateEmailError => e
          render_signup_error(e.message)
        end

        def login_get
          erb :"auth/login"
        end

        def login_post
          user = settings.authenticator.authenticate(
            email: params[:email].to_s,
            password: params[:password].to_s
          )
          session[:user_id] = user.id
          redirect "/vote"
        rescue BoardgamesVoting::Auth::InvalidCredentialsError => e
          render_login_error(e.message)
        end

        def logout_post
          session.clear
          redirect "/login"
        end

        private

        def signup_params
          {
            email: params[:email].to_s,
            password: params[:password].to_s,
            display_name: params[:display_name].to_s
          }
        end

        def render_signup_error(message)
          status 422
          @error_message = message
          @email = params[:email].to_s
          @display_name = params[:display_name].to_s
          erb :"auth/signup"
        end

        def render_login_error(message)
          status 401
          @error_message = message
          @email = params[:email].to_s
          erb :"auth/login"
        end
      end
    end
  end
end
