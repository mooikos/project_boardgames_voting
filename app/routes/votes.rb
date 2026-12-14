# frozen_string_literal: true

require "uri"

module BoardgamesVoting
  module Routes
    module Votes
      def self.registered(app)
        app.helpers Helpers

        app.before("/votes") { require_login! }
        app.get("/votes") { votes_get }
        app.post("/votes") { votes_post }

        app.before("/votes/new") { require_login! }
        app.get("/votes/new") { votes_new_get }
      end

      module Helpers
        OUTCOMES = { "left" => :left, "right" => :right, "skip" => :skip }.freeze
        PAGE_SIZE = BoardgamesVoting::Votes::Repository::DEFAULT_LIMIT

        def votes_get
          @boardgames = settings.boardgames_repo.all
          @selected_boardgame_id = parse_optional_positive_int(params[:boardgame_id])
          assign_votes_page(games_by_id(@boardgames))
          erb :"votes/index"
        end

        def votes_new_get
          games = settings.boardgames_repo.all
          matchup = voting_engine(games.map(&:id)).next_matchup
          assign_matchup_games(games, matchup) if matchup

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

        def votes_page_path(page_number)
          query = { page: page_number }
          query[:boardgame_id] = @selected_boardgame_id if @selected_boardgame_id
          "/votes?#{URI.encode_www_form(query)}"
        end

        private

        def assign_votes_page(by_id)
          total_count = settings.votes_repo.count_for_voter(
            voter_id: current_user.id,
            boardgame_id: @selected_boardgame_id
          )
          @total_pages = [(total_count.to_f / PAGE_SIZE).ceil, 1].max
          @page = clamp_page(parse_optional_positive_int(params[:page]) || 1, @total_pages)
          @vote_entries = fetch_vote_entries(by_id)
        end

        def fetch_vote_entries(by_id)
          recorded_votes = settings.votes_repo.list_for_voter(
            voter_id: current_user.id,
            boardgame_id: @selected_boardgame_id,
            limit: PAGE_SIZE,
            offset: (@page - 1) * PAGE_SIZE
          )
          recorded_votes.map { |vote| build_vote_entry(vote, by_id) }
        end

        def build_vote_entry(vote, by_id)
          left_game = by_id[vote.left_id]
          right_game = by_id[vote.right_id]
          {
            vote:,
            summary: format_vote_summary(vote.outcome, left_game, right_game),
            recorded_date: vote.recorded_at.utc.strftime("%Y-%m-%d")
          }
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

        def record_user_vote(matchup:, outcome:)
          vote = voting_engine(settings.boardgames_repo.all_ids).vote(matchup:, outcome:)
          settings.votes_repo.record(voter_id: current_user.id, vote:)
        end

        def build_matchup
          left_id = Integer(params[:left_id], 10)
          right_id = Integer(params[:right_id], 10)
          PairwiseVoting::Matchup.new(left_id:, right_id:)
        end

        def assign_matchup_games(games, matchup)
          by_id = games_by_id(games)
          @left_game = by_id[matchup.left_id]
          @right_game = by_id[matchup.right_id]
        end

        def parse_outcome(raw_outcome)
          OUTCOMES[raw_outcome.to_s]
        end
      end
    end
  end
end
