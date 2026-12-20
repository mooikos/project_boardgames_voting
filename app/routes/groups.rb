# frozen_string_literal: true

module BoardgamesVoting
  module Routes
    module Groups
      def self.registered(app)
        app.helpers Helpers
        register_collection_routes(app)
        register_member_routes(app)
      end

      def self.register_collection_routes(app)
        app.before("/groups") { require_login! }
        app.get("/groups") { groups_get }
        app.post("/groups") { groups_post }

        app.before("/groups/new") { require_login! }
        app.get("/groups/new") { groups_new_get }
      end

      def self.register_member_routes(app)
        app.before("/groups/:id") { require_login! }
        app.get("/groups/:id") { groups_show_get }
        app.patch("/groups/:id") { groups_patch }

        app.before("/groups/:id/edit") { require_login! }
        app.get("/groups/:id/edit") { groups_edit_get }
      end

      module Helpers
        def groups_get
          @groups = settings.groups_repo.for_user(current_user.id)
          @pending_invitations_count = settings.group_invitations_repo.count_for_invitee(current_user.id)
          erb :"groups/index"
        end

        def groups_new_get
          @name = ""
          @error = nil
          erb :"groups/new"
        end

        def groups_post
          @name = params[:name].to_s.strip
          group = settings.groups_repo.create(name: @name, creator_id: current_user.id)
          redirect "/groups/#{group.id}/members"
        rescue ArgumentError => e
          status 422
          @error = e.message
          erb :"groups/new"
        end

        def groups_show_get
          @group = load_member_group(params[:id])
          return unless @group

          redirect "/groups/#{@group.id}/recommender"
        end

        def groups_edit_get
          @group = load_member_group(params[:id])
          return unless @group

          @name = @group.name
          @notice_message = session.delete(:group_notice)
          @error = nil
          erb :"groups/edit"
        end

        def groups_patch
          @group = load_member_group(params[:id])
          return unless @group

          apply_group_rename
        rescue ArgumentError => e
          render_group_edit_error(e.message)
        end

        private

        def apply_group_rename
          @name = params[:name].to_s.strip
          settings.groups_repo.rename(group_id: @group.id, name: @name)
          session[:group_notice] = "Group name updated."
          redirect "/groups/#{@group.id}/edit"
        end

        def render_group_edit_error(message)
          status 422
          @error = message
          erb :"groups/edit"
        end

        def load_member_group(raw_id)
          group_id = parse_positive_int(raw_id)
          unless group_id
            render_invalid_group_id
            return nil
          end

          group = settings.groups_repo.find_for_member(group_id:, user_id: current_user.id)
          render_missing_group_page unless group
          group
        end

        def render_invalid_group_id
          render_error(status_code: 400, title: "Invalid request", message: "A valid group ID is required.")
        end

        def render_missing_group_page
          render_error(status_code: 404, title: "Group not found", message: "That group could not be found.")
        end
      end
    end
  end
end
