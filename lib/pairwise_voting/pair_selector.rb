# frozen_string_literal: true

module PairwiseVoting
  class PairSelector
    def initialize(item_ids:)
      sorted_ids = item_ids.uniq.sort
      raise InsufficientItemsError, "At least 2 distinct items are required" if sorted_ids.size < 2

      @items = sorted_ids.to_h { |id| [id, { compared: 0 }] }
      @total_pairs = sorted_ids.size * (sorted_ids.size - 1) / 2
      @total_compared = 0
    end

    def select
      position = rand(@total_pairs - @total_compared)
      item_ids = @items.keys

      @items.each_with_index do |(first_element_id, first_element), first_element_index|
        remaining_for_item = (@items.size - 1 - first_element_index) - first_element[:compared]
        if position < remaining_for_item
          second_element_id = item_ids[first_element_index + 1 + position]
          return Matchup.new(left_id: first_element_id, right_id: second_element_id)
        end

        position -= remaining_for_item
      end
    end
  end
end
