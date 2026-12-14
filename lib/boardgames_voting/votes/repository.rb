# frozen_string_literal: true

require_relative "../../pairwise_voting"

module BoardgamesVoting
  module Votes
    class Repository
      def initialize(db)
        @db = db
      end

      def record(voter_id:, vote:)
        votes.insert(
          voter_id:,
          left_id: vote.matchup.left_id,
          right_id: vote.matchup.right_id,
          outcome: vote.outcome.to_s,
          recorded_at: Time.now.utc
        )
        vote
      end

      def for_voter(voter_id)
        votes.where(voter_id:).map { |row| build_vote(row) }
      end

      def delete_for_voter_and_boardgame(voter_id:, boardgame_id:)
        votes
          .where(voter_id:)
          .where(Sequel.|({ left_id: boardgame_id }, { right_id: boardgame_id }))
          .delete
      end

      private

      def votes
        @db[:votes]
      end

      def build_vote(row)
        matchup = PairwiseVoting::Matchup.new(left_id: row[:left_id], right_id: row[:right_id])
        PairwiseVoting::Vote.new(matchup:, outcome: row[:outcome].to_sym)
      end
    end
  end
end
