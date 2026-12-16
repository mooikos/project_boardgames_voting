# frozen_string_literal: true

require_relative "../../pairwise_voting"
require_relative "recorded_vote"

module BoardgamesVoting
  module Votes
    class Repository
      DEFAULT_LIMIT = 20

      def initialize(db)
        @db = db
      end

      def record(voter_id:, vote:, recorded_at: Time.now.utc)
        votes.insert(
          voter_id:,
          left_id: vote.matchup.left_id,
          right_id: vote.matchup.right_id,
          outcome: vote.outcome.to_s,
          recorded_at:
        )
        vote
      end

      def for_voter(voter_id)
        votes.where(voter_id:).map { |row| build_vote(row) }
      end

      def list_for_voter(voter_id:, boardgame_id: nil, limit: DEFAULT_LIMIT, offset: 0)
        voter_dataset(voter_id:, boardgame_id:)
          .order(Sequel.desc(:recorded_at), Sequel.desc(:id))
          .limit(limit, offset)
          .map { |row| build_recorded_vote(row) }
      end

      def count_for_voter(voter_id:, boardgame_id: nil)
        voter_dataset(voter_id:, boardgame_id:).count
      end

      def compared_boardgame_ids_for_voter(voter_id)
        votes.where(voter_id:).select_map(%i[left_id right_id]).flatten.uniq
      end

      def find_for_voter(id:, voter_id:)
        row = votes.where(id:, voter_id:).first
        return nil unless row

        build_recorded_vote(row)
      end

      def update_outcome(id:, voter_id:, outcome:)
        updated = votes.where(id:, voter_id:).update(outcome: outcome.to_s)
        return nil if updated.zero?

        find_for_voter(id:, voter_id:)
      end

      def delete_for_voter(id:, voter_id:)
        votes.where(id:, voter_id:).delete
      end

      def delete_for_voter_and_boardgame(voter_id:, boardgame_id:)
        voter_dataset(voter_id:, boardgame_id:).delete
      end

      private

      def votes
        @db[:votes]
      end

      def voter_dataset(voter_id:, boardgame_id: nil)
        dataset = votes.where(voter_id:)
        return dataset unless boardgame_id

        dataset.where(Sequel.|({ left_id: boardgame_id }, { right_id: boardgame_id }))
      end

      def build_vote(row)
        matchup = PairwiseVoting::Matchup.new(left_id: row[:left_id], right_id: row[:right_id])
        PairwiseVoting::Vote.new(matchup:, outcome: row[:outcome].to_sym)
      end

      def build_recorded_vote(row)
        RecordedVote.new(
          id: row[:id],
          voter_id: row[:voter_id],
          left_id: row[:left_id],
          right_id: row[:right_id],
          outcome: row[:outcome].to_sym,
          recorded_at: row[:recorded_at]
        )
      end
    end
  end
end
