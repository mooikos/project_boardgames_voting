# frozen_string_literal: true

module BoardgamesVoting
  module Routes
    module UsersGroupInvitations
      def self.registered(app)
        app.helpers Helpers

        app.before("/users/me/group_invitations") { require_login! }
        app.get("/users/me/group_invitations") { users_me_group_invitations_get }

        app.before("/users/me/group_invitations/:id") { require_login! }
        app.delete("/users/me/group_invitations/:id") { users_me_group_invitations_delete }
      end

      module Helpers
        def users_me_group_invitations_get
          @invitations = settings.group_invitations_repo.for_invitee(current_user.id)
          erb :"users/group_invitations"
        end

        def users_me_group_invitations_delete
          invitation_id = parse_positive_int(params[:id])
          return render_invalid_invitation unless invitation_id

          deleted = settings.group_invitations_repo.delete_for_invitee(id: invitation_id, invitee_id: current_user.id)
          return render_missing_invitation if deleted.zero?

          redirect "/users/me/group_invitations"
        end

        private

        def render_invalid_invitation
          render_error(status_code: 400, title: "Invalid request", message: "A valid invitation ID is required.")
        end

        def render_missing_invitation
          render_error(status_code: 404, title: "Invitation not found", message: "That invitation could not be found.")
        end
      end
    end
  end
end
