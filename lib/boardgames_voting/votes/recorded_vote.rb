# frozen_string_literal: true

module BoardgamesVoting
  module Votes
    RecordedVote = Data.define(:id, :voter_id, :left_id, :right_id, :outcome, :recorded_at)
  end
end
