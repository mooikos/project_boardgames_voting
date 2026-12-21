# frozen_string_literal: true

require "date"

module BoardgamesVoting
  module Routes
    module GroupRecommender
      def self.registered(app)
        app.helpers Actions, ViewHelpers, FilterHelpers, RecommenderHelpers

        app.before("/groups/:group_id/recommender") { require_login! }
        app.get("/groups/:group_id/recommender") { groups_recommender_get }

        app.before("/groups/:group_id/recommender/guide") { require_login! }
        app.get("/groups/:group_id/recommender/guide") { groups_recommender_guide_get }
      end

      module Actions
        def groups_recommender_get
          @group = load_recommender_group(params[:group_id])
          return unless @group

          assign_recommender_data
          erb :"groups/recommender/index"
        end

        def groups_recommender_guide_get
          @group = load_recommender_group(params[:group_id])
          return unless @group

          @sandbox = evaluate_guide_sandbox
          erb :"groups/recommender/guide"
        end
      end

      module ViewHelpers
        def format_last_played(played_on, today: Date.today)
          return nil unless played_on

          days_ago = (today - played_on).to_i
          return "Last played today" if days_ago <= 0
          return "Last played yesterday" if days_ago == 1
          return "Last played #{days_ago} days ago" if days_ago <= 365

          "Last played #{played_on.iso8601}"
        end

        def log_play_path(group_id:, boardgame_id:, participant_ids:)
          pairs = [["boardgame_id", boardgame_id]]
          participant_ids.each { |id| pairs << ["participant_ids[]", id] }
          "/groups/#{group_id}/plays/new?#{Rack::Utils.build_query(pairs)}"
        end

        def format_signed_score(value)
          return "+#{value}" if value.positive?

          value.to_s
        end

        def format_sample_last_played(game)
          return "Never logged" unless game.last_played_days_ago
          return "Yesterday" if game.last_played_days_ago == 1

          "#{game.last_played_days_ago} days ago"
        end
      end

      module FilterHelpers
        private

        def assign_recommender_filters(members)
          submitted = params[:submitted] == "1"
          @selected_participants = select_participants(members:, submitted:)
          @selected_participant_ids = @selected_participants.to_set(&:id)
          @owned_only = owned_only_selected?(submitted:)
          @metadata_filter = BoardgamesVoting::Boardgames::MetadataFilter.from_params(params)
          @scoring_weights = BoardgamesVoting::Groups::ScoringWeights.from_params(params)
        end

        def select_participants(members:, submitted:)
          return [] if params[:participants] == "none"
          return members unless submitted || params.key?("participant_ids")

          requested_ids = Array(params[:participant_ids]).filter_map { |raw| parse_positive_int(raw) }.to_set
          members.select { |member| requested_ids.include?(member.id) }
        end

        def owned_only_selected?(submitted:)
          return false if params[:owned_only] == "0"
          return params[:owned_only] == "1" if submitted

          true
        end

        def evaluate_guide_sandbox
          participant_ids = requested_sandbox_participant_ids
          scoring_weights = BoardgamesVoting::Groups::ScoringWeights.from_params(params)
          BoardgamesVoting::Groups::RecommenderGuideSandbox.evaluate(participant_ids:, scoring_weights:)
        end

        def requested_sandbox_participant_ids
          return [] if params[:participants] == "none"
          return nil unless params[:submitted] == "1" || params.key?("participant_ids")

          Array(params[:participant_ids]).filter_map { |raw| parse_positive_int(raw) }
        end
      end

      module RecommenderHelpers
        private

        def load_recommender_group(raw_group_id)
          group_id = parse_positive_int(raw_group_id)
          unless group_id
            render_invalid_recommender_request
            return nil
          end

          group = settings.groups_repo.find_for_member(group_id:, user_id: current_user.id)
          render_missing_recommender_group unless group
          group
        end

        def assign_recommender_data
          @members = settings.groups_repo.members(@group.id)
          assign_recommender_filters(@members)
          item_ids = settings.boardgames_repo.all_ids
          @insufficient_games = item_ids.size < 2
          @ranked_games = compute_recommendations(item_ids:)
        end

        def compute_recommendations(item_ids:)
          if @insufficient_games || @selected_participants.empty?
            @unfiltered_ranked_count = 0
            return []
          end

          ranked = rank_participants_boardgames(item_ids:, participants: @selected_participants)
          @unfiltered_ranked_count = ranked.size
          apply_recommender_filters(ranked)
        end

        def apply_recommender_filters(ranked)
          owned_ids = participant_owned_game_ids
          ranked.select do |entry|
            ownership_ok = !@owned_only || owned_ids.include?(entry.boardgame.id)
            ownership_ok && @metadata_filter.matches?(entry.boardgame)
          end
        end

        def participant_owned_game_ids
          return Set.new unless @owned_only

          settings.users_owned_repo.boardgame_ids_for_users(@selected_participants.map(&:id))
        end

        def rank_participants_boardgames(item_ids:, participants:)
          participant_ids = participants.map(&:id)
          member_profiles = participants.map { |member| build_recommender_profile(member:, item_ids:) }
          boardgames = load_recommender_boardgames(member_profiles:, participant_ids:)
          last_played_by_game_id = settings.group_plays_repo.last_played_by_boardgame(
            group_id: @group.id, participant_ids:
          )
          active_group_ranker.rank(boardgames:, member_profiles:, last_played_by_game_id:)
        end

        def load_recommender_boardgames(member_profiles:, participant_ids:)
          compared_ids = recommender_compared_game_ids(member_profiles)
          expanded = settings.users_owned_repo.max_expanded_players_for_users(participant_ids)
          settings.boardgames_repo.find_by_ids(compared_ids).map do |game|
            game.with_expanded_max_players(expanded[game.id])
          end
        end

        def active_group_ranker
          return settings.group_ranker if @scoring_weights.default?

          BoardgamesVoting::Groups::Ranker.new(rules: @scoring_weights.build_rules)
        end

        def recommender_compared_game_ids(member_profiles)
          member_profiles.flat_map do |profile|
            profile.ratings_by_game_id.filter_map { |id, rating| id if rating.comparisons.positive? }
          end.uniq
        end

        def build_recommender_profile(member:, item_ids:)
          votes = settings.votes_repo.for_voter(member.id)
          unplayed_game_ids = settings.users_unplayed_repo.boardgame_ids_for_user(member.id)
          ratings_by_game_id = build_member_ratings(item_ids:, votes:, unplayed_game_ids:)
          total_comparisons = votes.count { |vote| vote.outcome != :skip }
          BoardgamesVoting::Groups::MemberProfile.new(
            user_id: member.id, ratings_by_game_id:, unplayed_game_ids:, total_comparisons:
          )
        end

        def build_member_ratings(item_ids:, votes:, unplayed_game_ids:)
          engine = PairwiseVoting::Engine.new(item_ids:, votes:, excluded_item_ids: unplayed_game_ids)
          engine.rankings.to_h { |rating| [rating.item_id, rating] }
        end

        def render_invalid_recommender_request
          render_error(status_code: 400, title: "Invalid request", message: "A valid group ID is required.")
        end

        def render_missing_recommender_group
          render_error(status_code: 404, title: "Group not found", message: "That group could not be found.")
        end
      end
    end
  end
end
