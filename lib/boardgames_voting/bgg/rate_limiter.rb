# frozen_string_literal: true

module BoardgamesVoting
  module Bgg
    class RateLimiter
      DEFAULT_MAX_REQUESTS = 15
      DEFAULT_WINDOW_SECONDS = 60

      def initialize(max_requests: DEFAULT_MAX_REQUESTS, window_seconds: DEFAULT_WINDOW_SECONDS,
                     clock: Time.method(:now))
        @max_requests = max_requests
        @window_seconds = window_seconds
        @clock = clock
        @mutex = Mutex.new
        @requests_by_key = {}
      end

      def allow?(key)
        @mutex.synchronize do
          now = @clock.call
          timestamps = prune_expired(key, now)
          return false if timestamps.size >= @max_requests

          timestamps << now
          @requests_by_key[key] = timestamps
          true
        end
      end

      def retry_after_seconds(key)
        @mutex.synchronize do
          now = @clock.call
          timestamps = prune_expired(key, now)
          return 0 if timestamps.size < @max_requests

          remaining = (@window_seconds - (now - timestamps.first)).ceil
          [remaining, 1].max
        end
      end

      private

      def prune_expired(key, now)
        cutoff = now - @window_seconds
        timestamps = (@requests_by_key[key] || []).select { |timestamp| timestamp > cutoff }
        if timestamps.empty?
          @requests_by_key.delete(key)
        else
          @requests_by_key[key] = timestamps
        end
        timestamps
      end
    end
  end
end
