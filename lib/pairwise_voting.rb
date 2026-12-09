# frozen_string_literal: true

module PairwiseVoting
  class Error < StandardError; end
  class InsufficientItemsError < Error; end
  class UnknownOutcomeError < Error; end
  class InvalidVoteError < Error; end
  class DuplicateVoteError < InvalidVoteError; end

  Matchup = Data.define(:left_id, :right_id)
  Vote = Data.define(:matchup, :outcome)
  Rating = Data.define(:item_id, :score, :comparisons)
end

require_relative "pairwise_voting/pair_selector"
require_relative "pairwise_voting/engine"
