# frozen_string_literal: true

module BoardgamesVoting
  module Routes
    module Votes
      def self.registered(app)
        app.helpers Helpers

        app.before("/votes") { require_login! }
        app.post("/votes") { votes_post }

        app.before("/votes/new") { require_login! }
        app.get("/votes/new") { votes_new_get }
      end

      module Helpers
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
          record_user_vote(matchup: build_matchup, outcome: parse_outcome(params[:direction]))
          redirect "/votes/new"
        rescue ArgumentError, PairwiseVoting::Error
          redirect "/votes/new"
        end

        private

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

        def parse_outcome(raw_direction)
          case raw_direction.to_s
          when "left"
            :left
          when "right"
            :right
          end
        end
      end
    end
  end
end
