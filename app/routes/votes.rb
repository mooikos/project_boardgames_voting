# frozen_string_literal: true

require "uri"

module BoardgamesVoting
  module Routes
    module Votes
      def self.registered(app)
        app.helpers Actions, HistoryHelpers
        register_collection_routes(app)
        register_member_routes(app)
      end

      def self.register_collection_routes(app)
        app.before("/votes") { require_login! }
        app.get("/votes") { votes_get }
        app.post("/votes") { votes_post }

        app.before("/votes/new") { require_login! }
        app.get("/votes/new") { votes_new_get }
      end

      def self.register_member_routes(app)
        app.before("/votes/:id/edit") { require_login! }
        app.get("/votes/:id/edit") { votes_edit_get }

        app.before("/votes/:id") { require_login! }
        app.patch("/votes/:id") { votes_patch }
        app.delete("/votes/:id") { votes_delete }
      end

      module Actions
        OUTCOMES = { "left" => :left, "right" => :right, "skip" => :skip }.freeze

        def votes_get
          @selected_boardgame_id = parse_optional_positive_int(params[:boardgame_id])
          @boardgames = load_filter_boardgames(@selected_boardgame_id)
          assign_votes_page
          erb :"votes/index"
        end

        def votes_new_get
          matchup = voting_engine(settings.boardgames_repo.all_ids).next_matchup
          assign_matchup_games(matchup) if matchup

          erb :"votes/new"
        rescue PairwiseVoting::InsufficientItemsError
          @insufficient_games = true
          erb :"votes/new"
        end

        def votes_post
          record_user_vote(matchup: build_matchup, outcome: parse_outcome(params[:outcome]))
          redirect "/votes/new"
        rescue ArgumentError, PairwiseVoting::Error
          redirect "/votes/new"
        end

        def votes_edit_get
          vote_id = parse_optional_positive_int(params[:id])
          return render_invalid_vote_request unless vote_id

          @vote = settings.votes_repo.find_for_voter(id: vote_id, voter_id: current_user.id)
          return render_missing_vote unless @vote

          assign_edit_games(@vote)
          erb :"votes/edit"
        end

        def votes_patch
          vote_id = parse_optional_positive_int(params[:id])
          outcome = parse_outcome(params[:outcome])
          return render_invalid_vote_request unless vote_id && outcome

          updated = settings.votes_repo.update_outcome(id: vote_id, voter_id: current_user.id, outcome:)
          return render_missing_vote unless updated

          redirect "/votes"
        end

        def votes_delete
          vote_id = parse_optional_positive_int(params[:id])
          return render_invalid_vote_request unless vote_id

          deleted = settings.votes_repo.delete_for_voter(id: vote_id, voter_id: current_user.id)
          return render_missing_vote if deleted.zero?

          redirect "/votes"
        end

        private

        def assign_edit_games(vote)
          @left_game = settings.boardgames_repo.find(vote.left_id)
          @right_game = settings.boardgames_repo.find(vote.right_id)
          @summary = format_vote_summary(vote.outcome, @left_game, @right_game)
        end

        def record_user_vote(matchup:, outcome:)
          vote = voting_engine(settings.boardgames_repo.all_ids).vote(matchup:, outcome:)
          settings.votes_repo.record(voter_id: current_user.id, vote:)
        end

        def build_matchup
          left_id = Integer(params[:left_id], 10)
          right_id = Integer(params[:right_id], 10)
          PairwiseVoting::Matchup.new(left_id:, right_id:)
        end

        def assign_matchup_games(matchup)
          by_id = games_by_id(settings.boardgames_repo.find_by_ids([matchup.left_id, matchup.right_id]))
          @left_game = by_id[matchup.left_id]
          @right_game = by_id[matchup.right_id]
        end

        def parse_outcome(raw_outcome)
          OUTCOMES[raw_outcome.to_s]
        end

        def render_invalid_vote_request
          render_error(status_code: 400, title: "Invalid comparison", message: "The comparison request is not valid.")
        end

        def render_missing_vote
          render_error(status_code: 404, title: "Comparison not found", message: "That comparison could not be found.")
        end
      end

      module HistoryHelpers
        PAGE_SIZE = BoardgamesVoting::Votes::Repository::DEFAULT_LIMIT

        def votes_page_path(page_number)
          query = { page: page_number }
          query[:boardgame_id] = @selected_boardgame_id if @selected_boardgame_id
          "/votes?#{URI.encode_www_form(query)}"
        end

        private

        def load_filter_boardgames(selected_boardgame_id)
          ids = settings.votes_repo.compared_boardgame_ids_for_voter(current_user.id)
          ids << selected_boardgame_id if selected_boardgame_id
          settings.boardgames_repo.find_by_ids(ids)
        end

        def assign_votes_page
          total_count = settings.votes_repo.count_for_voter(
            voter_id: current_user.id,
            boardgame_id: @selected_boardgame_id
          )
          @total_pages = [(total_count.to_f / PAGE_SIZE).ceil, 1].max
          @page = clamp_page(parse_optional_positive_int(params[:page]) || 1, @total_pages)
          @vote_entries = fetch_vote_entries
        end

        def fetch_vote_entries
          recorded_votes = settings.votes_repo.list_for_voter(
            voter_id: current_user.id,
            boardgame_id: @selected_boardgame_id,
            limit: PAGE_SIZE,
            offset: (@page - 1) * PAGE_SIZE
          )
          by_id = load_games_for_votes(recorded_votes)
          recorded_votes.map { |vote| build_vote_entry(vote, by_id) }
        end

        def load_games_for_votes(recorded_votes)
          game_ids = recorded_votes.flat_map { |vote| [vote.left_id, vote.right_id] }
          games_by_id(settings.boardgames_repo.find_by_ids(game_ids))
        end

        def build_vote_entry(vote, by_id)
          left_game = by_id[vote.left_id]
          right_game = by_id[vote.right_id]
          names = vote_pair_names(vote.outcome, left_game, right_game)
          {
            vote:,
            primary_name: names[:primary_name],
            secondary_name: names[:secondary_name],
            recorded_at_label: vote.recorded_at.utc.strftime("%Y-%m-%d %H:%M UTC")
          }
        end

        def vote_pair_names(outcome, left_game, right_game)
          if outcome == :right
            { primary_name: right_game.name, secondary_name: left_game.name }
          else
            { primary_name: left_game.name, secondary_name: right_game.name }
          end
        end

        def format_vote_summary(outcome, left_game, right_game)
          case outcome
          when :left
            "Preferred #{left_game.name} over #{right_game.name}"
          when :right
            "Preferred #{right_game.name} over #{left_game.name}"
          when :skip
            "Skipped #{left_game.name} vs #{right_game.name}"
          end
        end

        def parse_optional_positive_int(raw_value)
          parsed = Integer(raw_value.to_s.strip, 10)
          return parsed if parsed.positive?

          nil
        rescue ArgumentError
          nil
        end

        def clamp_page(requested_page, total_pages)
          return total_pages if requested_page > total_pages

          requested_page
        end
      end
    end
  end
end
