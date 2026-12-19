# frozen_string_literal: true

module PairwiseVoting
  class Engine
    VALID_OUTCOMES = %i[left right skip].freeze

    def initialize(item_ids:, votes: [], excluded_item_ids: [])
      @item_ids = item_ids.uniq
      @votes = votes
      @excluded_item_ids = excluded_item_ids.to_set
      compared_pairs = votes.map { |vote| [vote.matchup.left_id, vote.matchup.right_id] }
      @pair_selector = PairSelector.new(item_ids: @item_ids, compared_pairs:, excluded_ids: @excluded_item_ids)
    end

    def excluded_item_ids
      @excluded_item_ids.dup
    end

    def next_matchup
      scores = rankings.to_h { |rating| [rating.item_id, placement_rate(rating)] }
      @pair_selector.select(scores:)
    end

    def vote(matchup:, outcome:)
      validate_outcome!(outcome)
      @pair_selector.mark_compared(matchup.left_id, matchup.right_id)

      recorded_vote = Vote.new(matchup:, outcome:)
      @votes << recorded_vote
      recorded_vote
    end

    def rankings
      active_ids = @item_ids.reject { |id| @excluded_item_ids.include?(id) }
      results = calculate_results(active_ids)

      active_ids
        .map { |id| Rating.new(item_id: id, score: results[id][:score], comparisons: results[id][:comparisons]) }
        .sort_by { |rating| [-rating.score, rating.item_id.to_s] }
    end

    private

    def validate_outcome!(outcome)
      return if VALID_OUTCOMES.include?(outcome)

      raise UnknownOutcomeError, "Unknown outcome: #{outcome.inspect}"
    end

    def placement_rate(rating)
      (rating.score + 0.5) / (rating.comparisons + 1.0)
    end

    def calculate_results(active_ids)
      results = active_ids.to_h { |id| [id, { score: 0, comparisons: 0 }] }

      @votes.each do |vote|
        changes = score_changes_for(vote)
        next if excluded_vote?(vote)

        changes.each do |item_id, delta|
          results[item_id][:score] += delta
          results[item_id][:comparisons] += 1
        end
      end

      results
    end

    def excluded_vote?(vote)
      @excluded_item_ids.include?(vote.matchup.left_id) || @excluded_item_ids.include?(vote.matchup.right_id)
    end

    def score_changes_for(vote)
      case vote.outcome
      when :left
        { vote.matchup.left_id => 1, vote.matchup.right_id => 0 }
      when :right
        { vote.matchup.right_id => 1, vote.matchup.left_id => 0 }
      when :skip
        {}
      else
        raise UnknownOutcomeError, "Unknown outcome: #{vote.outcome.inspect}"
      end
    end
  end
end
