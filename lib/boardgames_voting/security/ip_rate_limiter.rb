# frozen_string_literal: true

require "json"
require "rack/request"

module BoardgamesVoting
  module Security
    CheckResult = Data.define(:allowed, :retry_after)

    # Thread-safe sliding-window rate limiter with a bounded key cap to prevent memory growth.
    class SlidingWindowLimiter
      DEFAULT_WINDOW_SECONDS = 60
      DEFAULT_MAX_KEYS = 10_000

      def initialize(max_requests:, window_seconds: DEFAULT_WINDOW_SECONDS,
                     max_keys: DEFAULT_MAX_KEYS, clock: Time.method(:now))
        @max_requests = max_requests
        @window_seconds = window_seconds
        @max_keys = max_keys
        @clock = clock
        @mutex = Mutex.new
        @requests_by_key = {}
      end

      def check(key)
        @mutex.synchronize do
          now = @clock.call
          timestamps = prune_key(key, now)
          return denied_result(timestamps, now) if timestamps.size >= @max_requests

          evict_if_full(now) if !@requests_by_key.key?(key) && @requests_by_key.size >= @max_keys
          record_hit(key, timestamps, now)
          CheckResult.new(allowed: true, retry_after: 0)
        end
      end

      private

      def prune_key(key, now)
        cutoff = now - @window_seconds
        timestamps = (@requests_by_key[key] || []).select { |timestamp| timestamp > cutoff }
        @requests_by_key.delete(key) if timestamps.empty?
        timestamps
      end

      def record_hit(key, timestamps, now)
        timestamps << now
        @requests_by_key.delete(key)
        @requests_by_key[key] = timestamps
      end

      def evict_if_full(now)
        cutoff = now - @window_seconds
        @requests_by_key.delete_if { |_key, timestamps| timestamps.none? { |timestamp| timestamp > cutoff } }
        @requests_by_key.shift if @requests_by_key.size >= @max_keys
      end

      def denied_result(timestamps, now)
        remaining = (@window_seconds - (now - timestamps.first)).ceil
        CheckResult.new(allowed: false, retry_after: [remaining, 1].max)
      end
    end

    # Rack middleware enforcing layered per-IP rate limits before requests reach Sinatra.
    class IpRateLimiter
      DEFAULT_LIMITS = { auth: 10, write: 60, global: 120 }.freeze
      EXEMPT_PREFIXES = %w[/stylesheets/ /javascripts/ /images/].freeze
      AUTH_PATHS = %w[/sessions /users].freeze
      WRITE_METHODS = %w[POST PATCH PUT DELETE].freeze

      def initialize(app, limits: DEFAULT_LIMITS, window_seconds: 60,
                     trust_fly_header: false, clock: Time.method(:now))
        @app = app
        @trust_fly_header = trust_fly_header
        @limiters = build_limiters(limits:, window_seconds:, clock:)
      end

      def call(env)
        request = Rack::Request.new(env)
        return @app.call(env) if exempt?(request.path_info)

        client_ip = extract_client_ip(env, request)
        denied = check_buckets(request, client_ip)
        return rate_limited_response(request, denied.retry_after) if denied

        @app.call(env)
      end

      private

      def build_limiters(limits:, window_seconds:, clock:)
        {
          auth: SlidingWindowLimiter.new(max_requests: limits.fetch(:auth), window_seconds:, clock:),
          write: SlidingWindowLimiter.new(max_requests: limits.fetch(:write), window_seconds:, clock:),
          global: SlidingWindowLimiter.new(max_requests: limits.fetch(:global), window_seconds:, clock:)
        }
      end

      def exempt?(path)
        return true if path == "/up"

        EXEMPT_PREFIXES.any? { |prefix| path.start_with?(prefix) }
      end

      def extract_client_ip(env, request)
        if @trust_fly_header
          fly_ip = env["HTTP_FLY_CLIENT_IP"].to_s.strip
          return fly_ip unless fly_ip.empty?
        end

        request.ip.to_s
      end

      def check_buckets(request, client_ip)
        applicable_buckets(request).each do |bucket|
          result = @limiters.fetch(bucket).check(client_ip)
          return result unless result.allowed
        end
        nil
      end

      def applicable_buckets(request)
        buckets = []
        buckets << :auth if auth_submission?(request)
        buckets << :write if write_or_search?(request)
        buckets << :global
        buckets
      end

      def auth_submission?(request)
        request.post? && AUTH_PATHS.include?(request.path_info)
      end

      def write_or_search?(request)
        WRITE_METHODS.include?(request.request_method) || request.path_info == "/bgg/search"
      end

      def rate_limited_response(request, retry_after)
        headers = { "retry-after" => retry_after.to_s }
        if request.path_info.start_with?("/bgg/")
          headers["content-type"] = "application/json; charset=utf-8"
          body = JSON.generate(error: "Too many requests. Please try again later.")
        else
          headers["content-type"] = "text/plain; charset=utf-8"
          body = "Too many requests. Please try again later."
        end
        [429, headers, [body]]
      end
    end
  end
end
