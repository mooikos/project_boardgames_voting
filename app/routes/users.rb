# frozen_string_literal: true

module BoardgamesVoting
  module Routes
    module Users
      def self.registered(app)
        app.helpers Helpers

        app.post("/users") { users_post }
        app.get("/users/new") { users_new_get }

        app.before("/users/me") { require_login! }
        app.patch("/users/me") { users_me_patch }

        app.before("/users/me/edit") { require_login! }
        app.get("/users/me/edit") { users_me_edit_get }
      end

      module Helpers
        INVALID_INVITE_MESSAGE = "A valid, unused invite code is required."

        def users_new_get
          erb :"users/new"
        end

        def users_post
          user = register_user
          return render_user_error(INVALID_INVITE_MESSAGE) unless user

          session[:user_id] = user.id
          redirect "/votes/new"
        rescue BoardgamesVoting::Auth::ValidationError, BoardgamesVoting::Auth::DuplicateEmailError => e
          render_user_error(e.message)
        end

        def users_me_edit_get
          @display_name = current_user.display_name
          @notice_message = session.delete(:account_notice)
          erb :"users/edit"
        end

        def users_me_patch
          settings.authenticator.update_display_name(
            user_id: current_user.id,
            display_name: params[:display_name].to_s
          )
          session[:account_notice] = "Display name updated."
          redirect "/users/me/edit"
        rescue BoardgamesVoting::Auth::ValidationError => e
          render_profile_error(e.message)
        end

        private

        def register_user
          return settings.authenticator.register(**user_params) unless settings.require_signup_invite?

          invite_code = params[:invite_code].to_s
          return nil unless settings.signup_invite_codes_repo.available?(invite_code)

          register_with_invite(invite_code)
        end

        def register_with_invite(invite_code)
          registered_user = nil
          settings.db.transaction do
            user = settings.authenticator.register(**user_params)
            raise Sequel::Rollback unless settings.signup_invite_codes_repo.claim?(code: invite_code, user_id: user.id)

            registered_user = user
          end
          registered_user
        end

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
          @invite_code = params[:invite_code].to_s
          erb :"users/new"
        end

        def render_profile_error(message)
          status 422
          @error_message = message
          @display_name = params[:display_name].to_s
          erb :"users/edit"
        end
      end
    end
  end
end
