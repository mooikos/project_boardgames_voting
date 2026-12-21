# frozen_string_literal: true

module BoardgamesVoting
  module Routes
    module GroupInvitations
      def self.registered(app)
        app.helpers Helpers

        app.before("/groups/:group_id/invitations") { require_login! }
        app.get("/groups/:group_id/invitations") { groups_invitations_get }
        app.post("/groups/:group_id/invitations") { groups_invitations_post }

        app.before("/groups/:group_id/invitations/new") { require_login! }
        app.get("/groups/:group_id/invitations/new") { groups_invitations_new_get }

        app.before("/groups/:group_id/invitations/:id") { require_login! }
        app.delete("/groups/:group_id/invitations/:id") { groups_invitations_delete }
      end

      module Helpers
        def groups_invitations_get
          @group = load_member_group(params[:group_id])
          return unless @group

          @pending_invitations = settings.group_invitations_repo.for_group(@group.id)
          @recent_events = settings.group_invitations_repo.events_for_group(@group.id)
          erb :"groups/invitations/index"
        end

        def groups_invitations_new_get
          @group = load_member_group(params[:group_id])
          return unless @group

          @query = params[:query].to_s.strip
          @search_results = search_invite_candidates(group_id: @group.id, query: @query)
          erb :"groups/invitations/new"
        end

        def groups_invitations_post
          group = load_member_group(params[:group_id])
          return unless group

          invitee_id = parse_positive_int(params[:invitee_id])
          return render_invalid_group_invite_request unless invitee_id
          return render_missing_invitee unless settings.users_repo.find(invitee_id)

          invite_non_member(group_id: group.id, invitee_id:)
          redirect "/groups/#{group.id}/invitations"
        end

        def groups_invitations_delete
          group = load_member_group(params[:group_id])
          return unless group

          invitation_id = parse_positive_int(params[:id])
          return render_invalid_group_invite_request unless invitation_id

          cancel_group_invitation(group_id: group.id, invitation_id:)
        end

        private

        def cancel_group_invitation(group_id:, invitation_id:)
          deleted = settings.group_invitations_repo.delete_for_group(
            id: invitation_id, group_id:, actor_id: current_user.id
          )
          return render_missing_group_invite if deleted.zero?

          redirect "/groups/#{group_id}/invitations"
        end

        def load_member_group(raw_group_id)
          group_id = parse_positive_int(raw_group_id)
          unless group_id
            render_invalid_group_invite_request
            return nil
          end

          group = settings.groups_repo.find_for_member(group_id:, user_id: current_user.id)
          render_missing_member_group unless group
          group
        end

        def search_invite_candidates(group_id:, query:)
          return [] if query.empty?

          member_ids = settings.groups_repo.members(group_id).map(&:id)
          invited_ids = settings.group_invitations_repo.invited_user_ids_for_group(group_id).to_a
          settings.users_repo.search_by_display_name(query:, exclude_user_ids: member_ids + invited_ids)
        end

        def invite_non_member(group_id:, invitee_id:)
          return if settings.groups_repo.member?(group_id:, user_id: invitee_id)

          settings.group_invitations_repo.invite(group_id:, inviter_id: current_user.id, invitee_id:)
        end

        def render_invalid_group_invite_request
          render_error(status_code: 400, title: "Invalid request", message: "A valid group and user ID are required.")
        end

        def render_missing_member_group
          render_error(status_code: 404, title: "Group not found", message: "That group could not be found.")
        end

        def render_missing_invitee
          render_error(status_code: 404, title: "User not found", message: "That user could not be found.")
        end

        def render_missing_group_invite
          render_error(status_code: 404, title: "Invitation not found", message: "That invitation could not be found.")
        end
      end
    end
  end
end
