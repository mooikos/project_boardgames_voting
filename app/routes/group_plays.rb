# frozen_string_literal: true

require "date"

module BoardgamesVoting
  module Routes
    module GroupPlays
      PLAYS_PER_PAGE = 20

      def self.registered(app)
        app.helpers Actions, PlayHelpers
        register_collection_routes(app)
        register_member_routes(app)
      end

      def self.register_collection_routes(app)
        app.before("/groups/:group_id/plays") { require_login! }
        app.get("/groups/:group_id/plays") { groups_plays_get }
        app.post("/groups/:group_id/plays") { groups_plays_post }

        app.before("/groups/:group_id/plays/new") { require_login! }
        app.get("/groups/:group_id/plays/new") { groups_plays_new_get }
      end

      def self.register_member_routes(app)
        app.before("/groups/:group_id/plays/:id") { require_login! }
        app.delete("/groups/:group_id/plays/:id") { groups_plays_delete }
      end

      module Actions
        def groups_plays_get
          @group = load_play_group(params[:group_id])
          return unless @group

          assign_plays_index_data
          erb :"groups/plays/index"
        end

        def groups_plays_new_get
          @group = load_play_group(params[:group_id])
          return unless @group

          assign_new_play_form_data
          erb :"groups/plays/new"
        end

        def groups_plays_post
          @group = load_play_group(params[:group_id])
          return unless @group

          record_group_play
        rescue ArgumentError => e
          render_new_play_error(e.message)
        end

        def groups_plays_delete
          group = load_play_group(params[:group_id])
          return unless group

          play_id = parse_positive_int(params[:id])
          return render_invalid_play_request unless play_id

          deleted = settings.group_plays_repo.delete_for_group(id: play_id, group_id: group.id)
          return render_missing_play if deleted.zero?

          redirect "/groups/#{group.id}/plays"
        end
      end

      module PlayHelpers
        private

        def load_play_group(raw_group_id)
          group_id = parse_positive_int(raw_group_id)
          unless group_id
            render_invalid_play_request
            return nil
          end

          group = settings.groups_repo.find_for_member(group_id:, user_id: current_user.id)
          render_missing_play_group unless group
          group
        end

        def assign_plays_index_data
          @notice_message = session.delete(:play_notice)
          @total_plays = settings.group_plays_repo.count_for_group(@group.id)
          @total_pages = compute_total_pages(@total_plays)
          @page = resolve_plays_page(@total_pages)
          @plays = settings.group_plays_repo.list_for_group(
            @group.id, limit: PLAYS_PER_PAGE, offset: (@page - 1) * PLAYS_PER_PAGE
          )
        end

        def compute_total_pages(total_plays)
          [(total_plays.to_f / PLAYS_PER_PAGE).ceil, 1].max
        end

        def resolve_plays_page(total_pages)
          [parse_positive_int(params[:page]) || 1, total_pages].min
        end

        def assign_new_play_form_data
          @members = settings.groups_repo.members(@group.id)
          @boardgames = all_catalog_boardgames
          @selected_boardgame_id = parse_positive_int(params[:boardgame_id])
          @selected_participant_ids = initial_play_participant_ids(@members)
          @played_on = requested_played_on
          @notes = params[:notes].to_s
        end

        def all_catalog_boardgames
          settings.boardgames_repo.find_by_ids(settings.boardgames_repo.all_ids)
        end

        def requested_played_on
          raw = params[:played_on].to_s.strip
          return Date.today.iso8601 if raw.empty?

          raw
        end

        def initial_play_participant_ids(members)
          member_ids = members.to_set(&:id)
          requested = Array(params[:participant_ids]).filter_map { |raw| parse_positive_int(raw) }.to_set
          matched = member_ids & requested
          return matched unless matched.empty?

          member_ids
        end

        def record_group_play
          boardgame = find_selected_boardgame
          participant_ids = submitted_member_participant_ids
          new_play = build_new_play(boardgame_id: boardgame.id, participant_ids:)
          settings.group_plays_repo.record(new_play)
          session[:play_notice] = "Logged play for #{boardgame.name}."
          redirect "/groups/#{@group.id}/plays"
        end

        def find_selected_boardgame
          boardgame_id = parse_positive_int(params[:boardgame_id])
          raise ArgumentError, "Please select a boardgame from the catalog." unless boardgame_id

          boardgame = settings.boardgames_repo.find(boardgame_id)
          raise ArgumentError, "Please select a boardgame from the catalog." unless boardgame

          boardgame
        end

        def submitted_member_participant_ids
          member_ids = settings.groups_repo.members(@group.id).to_set(&:id)
          Array(params[:participant_ids]).filter_map { |raw| parse_positive_int(raw) }.select do |id|
            member_ids.include?(id)
          end
        end

        def build_new_play(boardgame_id:, participant_ids:)
          BoardgamesVoting::GroupPlays::NewPlay.new(
            group_id: @group.id,
            boardgame_id:,
            played_on: params[:played_on].to_s,
            participant_ids:,
            recorded_by_user_id: current_user.id,
            notes: params[:notes].to_s
          )
        end

        def render_new_play_error(message)
          status 422
          @error = message
          assign_new_play_form_data
          @selected_participant_ids = submitted_member_participant_ids.to_set
          erb :"groups/plays/new"
        end

        def render_invalid_play_request
          render_error(status_code: 400, title: "Invalid request", message: "A valid group and play ID are required.")
        end

        def render_missing_play_group
          render_error(status_code: 404, title: "Group not found", message: "That group could not be found.")
        end

        def render_missing_play
          render_error(status_code: 404, title: "Play not found", message: "That play record could not be found.")
        end
      end
    end
  end
end
