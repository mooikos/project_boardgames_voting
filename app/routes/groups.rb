# frozen_string_literal: true

module BoardgamesVoting
  module Routes
    module Groups
      def self.registered(app)
        app.helpers Helpers

        app.before("/groups") { require_login! }
        app.get("/groups") { groups_get }
        app.post("/groups") { groups_post }

        app.before("/groups/new") { require_login! }
        app.get("/groups/new") { groups_new_get }

        app.before("/groups/:id") { require_login! }
        app.get("/groups/:id") { groups_show_get }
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
          redirect "/groups/#{group.id}"
        rescue ArgumentError => e
          status 422
          @error = e.message
          erb :"groups/new"
        end

        def groups_show_get
          group_id = parse_positive_int(params[:id])
          return render_invalid_group_id unless group_id

          @group = settings.groups_repo.find_for_member(group_id:, user_id: current_user.id)
          return render_missing_group_page unless @group

          assign_group_show_data
          erb :"groups/show"
        end

        private

        def assign_group_show_data
          @members = settings.groups_repo.members(@group.id)
          item_ids = settings.boardgames_repo.all_ids
          if item_ids.size < 2
            @insufficient_games = true
            @ranked_games = []
            return
          end

          @insufficient_games = false
          @ranked_games = rank_group_boardgames(item_ids:, members: @members)
        end

        def rank_group_boardgames(item_ids:, members:)
          member_profiles = members.map { |member| build_member_profile(member:, item_ids:) }
          compared_ids = compared_game_ids(member_profiles)
          boardgames = settings.boardgames_repo.find_by_ids(compared_ids)
          settings.group_ranker.rank(boardgames:, member_profiles:)
        end

        def compared_game_ids(member_profiles)
          member_profiles.flat_map do |profile|
            profile.ratings_by_game_id.filter_map { |id, rating| id if rating.comparisons.positive? }
          end.uniq
        end

        def build_member_profile(member:, item_ids:)
          votes = settings.votes_repo.for_voter(member.id)
          unplayed_game_ids = settings.users_unplayed_repo.boardgame_ids_for_user(member.id)
          engine = PairwiseVoting::Engine.new(item_ids:, votes:, excluded_item_ids: unplayed_game_ids)
          ratings_by_game_id = engine.rankings.to_h { |rating| [rating.item_id, rating] }
          BoardgamesVoting::Groups::MemberProfile.new(
            user_id: member.id,
            ratings_by_game_id:,
            unplayed_game_ids:
          )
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
