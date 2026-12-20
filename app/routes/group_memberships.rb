# frozen_string_literal: true

module BoardgamesVoting
  module Routes
    module GroupMemberships
      def self.registered(app)
        app.helpers Helpers

        app.before("/groups/:group_id/members") { require_login! }
        app.get("/groups/:group_id/members") { groups_members_get }

        app.before("/groups/:group_id/memberships") { require_login! }
        app.post("/groups/:group_id/memberships") { groups_memberships_post }

        app.before("/groups/:group_id/memberships/:user_id") { require_login! }
        app.delete("/groups/:group_id/memberships/:user_id") { groups_memberships_delete }
      end

      module Helpers
        def groups_members_get
          group_id = parse_positive_int(params[:group_id])
          return render_invalid_membership_request unless group_id

          @group = settings.groups_repo.find_for_member(group_id:, user_id: current_user.id)
          return render_missing_group unless @group

          @members = settings.groups_repo.members(@group.id)
          erb :"groups/members"
        end

        def groups_memberships_post
          group_id = parse_positive_int(params[:group_id])
          return render_invalid_membership_request unless group_id

          accepted = settings.group_invitations_repo.accept(group_id:, invitee_id: current_user.id)
          return render_missing_group_invitation unless accepted

          redirect "/groups/#{group_id}"
        end

        def groups_memberships_delete
          group_id = parse_positive_int(params[:group_id])
          target_user_id = parse_positive_int(params[:user_id])
          return render_invalid_membership_request unless group_id && target_user_id

          remove_group_member(group_id:, target_user_id:)
        end

        private

        def remove_group_member(group_id:, target_user_id:)
          return render_missing_group unless settings.groups_repo.member?(group_id:, user_id: current_user.id)

          deleted = settings.groups_repo.remove_member(group_id:, user_id: target_user_id, actor_id: current_user.id)
          return render_missing_membership if deleted.zero?

          redirect membership_removal_redirect(group_id:, target_user_id:)
        end

        def membership_removal_redirect(group_id:, target_user_id:)
          if target_user_id == current_user.id
            "/groups"
          else
            "/groups/#{group_id}/members"
          end
        end

        def render_invalid_membership_request
          render_error(status_code: 400, title: "Invalid request", message: "A valid group and user ID are required.")
        end

        def render_missing_group_invitation
          render_error(status_code: 404, title: "Invitation not found", message: "No pending invitation was found.")
        end

        def render_missing_group
          render_error(status_code: 404, title: "Group not found", message: "That group could not be found.")
        end

        def render_missing_membership
          render_error(status_code: 404, title: "Member not found", message: "That member could not be found.")
        end
      end
    end
  end
end
