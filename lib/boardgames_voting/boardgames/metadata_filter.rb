# frozen_string_literal: true

module BoardgamesVoting
  module Boardgames
    MetadataFilter = Data.define(:players, :max_duration, :min_complexity, :max_complexity) do
      def self.from_params(params)
        new(
          players: parse_positive_integer(params[:players]),
          max_duration: parse_positive_integer(params[:max_duration]),
          min_complexity: parse_positive_float(params[:min_complexity]),
          max_complexity: parse_positive_float(params[:max_complexity])
        )
      end

      def self.parse_positive_integer(raw_value)
        parsed = Integer(raw_value.to_s.strip, 10)
        return parsed if parsed.positive?

        nil
      rescue ArgumentError
        nil
      end

      def self.parse_positive_float(raw_value)
        stripped = raw_value.to_s.strip
        return nil if stripped.empty?

        parsed = Float(stripped)
        return parsed if parsed.positive?

        nil
      rescue ArgumentError
        nil
      end

      def initialize(players: nil, max_duration: nil, min_complexity: nil, max_complexity: nil)
        super
      end

      def active?
        !(players.nil? && max_duration.nil? && min_complexity.nil? && max_complexity.nil?)
      end

      def matches?(boardgame)
        matches_players?(boardgame) && matches_duration?(boardgame) && matches_complexity?(boardgame)
      end

      private

      def matches_players?(boardgame)
        return true if players.nil?
        return false unless boardgame.min_players && boardgame.max_players

        players.between?(boardgame.min_players, boardgame.max_players)
      end

      def matches_duration?(boardgame)
        return true if max_duration.nil?

        effective_playtime = boardgame.max_playtime || boardgame.min_playtime
        return false unless effective_playtime

        effective_playtime <= max_duration
      end

      def matches_complexity?(boardgame)
        return true if min_complexity.nil? && max_complexity.nil?
        return false unless boardgame.complexity

        above_min = min_complexity.nil? || boardgame.complexity >= min_complexity
        below_max = max_complexity.nil? || boardgame.complexity <= max_complexity
        above_min && below_max
      end
    end
  end
end
