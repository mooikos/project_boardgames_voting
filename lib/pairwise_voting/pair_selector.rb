# frozen_string_literal: true

module PairwiseVoting
  class PairSelector
    DEFAULT_PLACEMENT_THRESHOLD = 5

    def initialize(item_ids:, compared_pairs: [], excluded_ids: [])
      sorted_ids = item_ids.uniq.sort
      raise InsufficientItemsError, "At least 2 distinct items are required" if sorted_ids.size < 2

      @compared_partners = sorted_ids.to_h { |id| [id, Set.new] }
      @excluded_ids = Set.new
      excluded_ids.each { |item_id| exclude(item_id) }
      compared_pairs.each { |first_id, second_id| mark_compared(first_id, second_id) }
    end

    def mark_compared(first_id, second_id)
      validate_pair_items!(first_id, second_id)
      raise DuplicateVoteError, "Pair has already been compared" if @compared_partners[first_id].include?(second_id)

      @compared_partners[first_id].add(second_id)
      @compared_partners[second_id].add(first_id)
    end

    def exclude(item_id)
      validate_item!(item_id)
      @excluded_ids.add(item_id)
    end

    def select(scores: {}, placement_threshold: DEFAULT_PLACEMENT_THRESHOLD)
      active_ids = active_item_ids
      comparison_counts = active_comparison_counts(active_ids)
      eligible_ids = eligible_first_items(active_ids, comparison_counts)
      return nil if eligible_ids.empty?

      first_id = pick_first_item(eligible_ids, comparison_counts, placement_threshold)
      partners = uncompared_partners_for(first_id, active_ids)
      second_id = pick_best_partner(first_id, partners, comparison_counts, scores)
      build_matchup(first_id, second_id)
    end

    private

    def validate_item!(item_id)
      return if @compared_partners.key?(item_id)

      raise InvalidVoteError, "Unknown item ID"
    end

    def validate_pair_items!(first_id, second_id)
      validate_item!(first_id)
      validate_item!(second_id)
      raise InvalidVoteError, "Pair items must be distinct" if first_id == second_id
    end

    def active_item_ids
      @compared_partners.keys.reject { |id| @excluded_ids.include?(id) }
    end

    def active_comparison_counts(active_ids)
      active_set = active_ids.to_set
      active_ids.to_h do |item_id|
        [item_id, @compared_partners[item_id].count { |partner_id| active_set.include?(partner_id) }]
      end
    end

    def eligible_first_items(active_ids, comparison_counts)
      max_partners = active_ids.size - 1
      active_ids.select { |id| comparison_counts[id] < max_partners }
    end

    def uncompared_partners_for(first_id, active_ids)
      compared = @compared_partners[first_id]
      active_ids.reject { |id| id == first_id || compared.include?(id) }
    end

    def pick_first_item(eligible_ids, comparison_counts, placement_threshold)
      needs_placement = eligible_ids.any? { |id| comparison_counts[id] < placement_threshold }
      return pick_least_compared(eligible_ids, comparison_counts) if needs_placement

      eligible_ids.sample
    end

    def pick_best_partner(first_id, partners, comparison_counts, scores)
      candidates = filter_closest_by_score(first_id, partners, scores)
      pick_least_compared(candidates, comparison_counts)
    end

    def filter_closest_by_score(first_id, partners, scores)
      return partners if scores.empty?

      first_score = scores.fetch(first_id, 0)
      min_distance = partners.map { |id| score_distance(first_score, scores.fetch(id, 0)) }.min
      partners.select { |id| score_distance(first_score, scores.fetch(id, 0)) == min_distance }
    end

    def score_distance(first_score, partner_score)
      (partner_score - first_score).abs.round(6)
    end

    def pick_least_compared(candidates, comparison_counts)
      minimum = candidates.map { |id| comparison_counts[id] }.min
      candidates.select { |id| comparison_counts[id] == minimum }.sample
    end

    def build_matchup(first_id, second_id)
      ordered = [first_id, second_id].shuffle
      Matchup.new(left_id: ordered.first, right_id: ordered.last)
    end
  end
end
