# frozen_string_literal: true

module PairwiseVoting
  class Engine
    VALID_OUTCOMES = %i[left right].freeze

    def initialize(item_ids:, votes: [])
      @item_ids = item_ids.uniq
      @votes = votes
      compared_pairs = votes.map { |vote| [vote.matchup.left_id, vote.matchup.right_id] }
      @pair_selector = PairSelector.new(item_ids: @item_ids, compared_pairs:)
    end

    def next_matchup
      @pair_selector.select
    end

    def vote(matchup:, outcome:)
      validate_outcome!(outcome)
      @pair_selector.mark_compared(matchup.left_id, matchup.right_id)

      recorded_vote = Vote.new(matchup:, outcome:)
      @votes << recorded_vote
      recorded_vote
    end

    def rankings
      results = calculate_results

      @item_ids
        .map { |id| Rating.new(item_id: id, score: results[id][:score], comparisons: results[id][:comparisons]) }
        .sort_by { |rating| [-rating.score, rating.item_id.to_s] }
    end

    private

    def validate_outcome!(outcome)
      return if VALID_OUTCOMES.include?(outcome)

      raise UnknownOutcomeError, "Unknown outcome: #{outcome.inspect}"
    end

    def calculate_results
      results = @item_ids.to_h { |id| [id, { score: 0, comparisons: 0 }] }

      @votes.each do |vote|
        score_changes_for(vote).each do |item_id, delta|
          results[item_id][:score] += delta
          results[item_id][:comparisons] += 1
        end
      end

      results
    end

    def score_changes_for(vote)
      case vote.outcome
      when :left
        { vote.matchup.left_id => 1, vote.matchup.right_id => -1 }
      when :right
        { vote.matchup.right_id => 1, vote.matchup.left_id => -1 }
      else
        raise UnknownOutcomeError, "Unknown outcome: #{vote.outcome.inspect}"
      end
    end
  end
end
