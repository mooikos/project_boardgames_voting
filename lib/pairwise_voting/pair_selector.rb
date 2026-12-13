# frozen_string_literal: true

module PairwiseVoting
  class PairSelector
    def initialize(item_ids:, compared_pairs: [], excluded_ids: [])
      sorted_ids = item_ids.uniq.sort
      raise InsufficientItemsError, "At least 2 distinct items are required" if sorted_ids.size < 2

      @items = sorted_ids.to_h { |id| [id, { compared_ids: Set.new }] }
      @excluded_ids = Set.new
      excluded_ids.each { |item_id| exclude(item_id) }
      compared_pairs.each { |first_id, second_id| mark_compared(first_id, second_id) }
    end

    def mark_compared(first_id, second_id)
      validate_pair_items!(first_id, second_id)

      pair = [first_id, second_id].sort
      compared_ids = @items[pair.first][:compared_ids]
      raise DuplicateVoteError, "Pair has already been compared" if compared_ids.include?(pair.last)

      compared_ids.add(pair.last)
    end

    def exclude(item_id)
      validate_item!(item_id)
      @excluded_ids.add(item_id)
    end

    def select
      active_ids = @items.keys.reject { |id| @excluded_ids.include?(id) }
      remaining_counts = remaining_counts_for(active_ids)
      remaining_total = remaining_counts.sum
      return nil if remaining_total.zero?

      pick_matchup(active_ids, remaining_counts, rand(remaining_total))
    end

    private

    def validate_item!(item_id)
      return if @items.key?(item_id)

      raise InvalidVoteError, "Unknown item ID"
    end

    def validate_pair_items!(first_id, second_id)
      validate_item!(first_id)
      validate_item!(second_id)
      raise InvalidVoteError, "Pair items must be distinct" if first_id == second_id
    end

    def remaining_counts_for(active_ids)
      active_set = active_ids.to_set
      active_ids.each_with_index.map do |item_id, index|
        compared_active_count = @items[item_id][:compared_ids].count { |partner_id| active_set.include?(partner_id) }
        (active_ids.size - 1 - index) - compared_active_count
      end
    end

    def pick_matchup(active_ids, remaining_counts, position)
      active_ids.each_with_index do |first_element_id, first_element_index|
        remaining_for_item = remaining_counts[first_element_index]
        if position < remaining_for_item
          return build_matchup(active_ids, first_element_id, first_element_index, position)
        end

        position -= remaining_for_item
      end
    end

    def build_matchup(active_ids, first_element_id, first_element_index, position)
      compared_ids = @items[first_element_id][:compared_ids]
      following_ids = active_ids[(first_element_index + 1)..]
      second_element_id = following_ids.reject { |id| compared_ids.include?(id) }[position]
      Matchup.new(left_id: first_element_id, right_id: second_element_id)
    end
  end
end
