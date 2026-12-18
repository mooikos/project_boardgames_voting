# frozen_string_literal: true

module BoardgamesVoting
  module Routes
    module GroupRankings
      def self.registered(app)
        app.helpers Helpers

        app.before("/groups/:group_id/rankings") { require_login! }
        app.get("/groups/:group_id/rankings") { groups_rankings_get }
      end

      module Helpers
        def groups_rankings_get
          @group = load_ranked_group_for_member(params[:group_id])
          return unless @group

          assign_group_rankings_data
          erb :"groups/rankings"
        end

        private

        def load_ranked_group_for_member(raw_group_id)
          group_id = parse_positive_int(raw_group_id)
          unless group_id
            render_invalid_group_rankings_request
            return nil
          end

          group = settings.groups_repo.find_for_member(group_id:, user_id: current_user.id)
          render_missing_group_rankings_page unless group
          group
        end

        def assign_group_rankings_data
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
          member_profiles = members.map { |member| build_group_member_profile(member:, item_ids:) }
          compared_ids = group_compared_game_ids(member_profiles)
          boardgames = settings.boardgames_repo.find_by_ids(compared_ids)
          settings.group_ranker.rank(boardgames:, member_profiles:)
        end

        def group_compared_game_ids(member_profiles)
          member_profiles.flat_map do |profile|
            profile.ratings_by_game_id.filter_map { |id, rating| id if rating.comparisons.positive? }
          end.uniq
        end

        def build_group_member_profile(member:, item_ids:)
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

        def render_invalid_group_rankings_request
          render_error(status_code: 400, title: "Invalid request", message: "A valid group ID is required.")
        end

        def render_missing_group_rankings_page
          render_error(status_code: 404, title: "Group not found", message: "That group could not be found.")
        end
      end
    end
  end
end
