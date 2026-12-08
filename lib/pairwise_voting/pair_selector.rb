# frozen_string_literal: true

module PairwiseVoting
  class PairSelector
    def initialize(item_ids:, votes: [])
      sorted_ids = item_ids.uniq.sort
      raise InsufficientItemsError, "At least 2 distinct items are required" if sorted_ids.size < 2

      @items = sorted_ids.to_h { |id| [id, { compared_ids: [] }] }
      @total_pairs = sorted_ids.size * (sorted_ids.size - 1) / 2
      @total_compared = 0
      votes.each { |vote| record_vote(winner_id: vote[:winner_id], loser_id: vote[:loser_id]) }
    end

    def record_vote(winner_id:, loser_id:)
      validate_vote_items!(winner_id, loser_id)

      pair = [winner_id, loser_id].sort
      compared_ids = @items[pair.first][:compared_ids]
      raise DuplicateVoteError, "Pair has already been compared" if compared_ids.include?(pair.last)

      compared_ids << pair.last
      @total_compared += 1
    end

    def select
      remaining_total = @total_pairs - @total_compared
      return nil if remaining_total.zero?

      position = rand(remaining_total)

      @items.each_with_index do |(first_element_id, first_element), first_element_index|
        remaining_for_item = remaining_pairs_for(first_element, first_element_index)
        if position < remaining_for_item
          return build_matchup(first_element_id, first_element, first_element_index, position)
        end

        position -= remaining_for_item
      end
    end

    private

    def validate_vote_items!(winner_id, loser_id)
      unless @items.key?(winner_id) && @items.key?(loser_id)
        raise InvalidVoteError, "Vote references an unknown item ID"
      end

      raise InvalidVoteError, "Vote items must be distinct" if winner_id == loser_id
    end

    def remaining_pairs_for(element, element_index)
      (@items.size - 1 - element_index) - element[:compared_ids].size
    end

    def build_matchup(first_element_id, first_element, first_element_index, position)
      following_ids = @items.keys[(first_element_index + 1)..]
      second_element_id = (following_ids - first_element[:compared_ids])[position]
      Matchup.new(left_id: first_element_id, right_id: second_element_id)
    end
  end
end
