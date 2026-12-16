# frozen_string_literal: true

require "stringio"

module BoardgamesVoting
  module Security
    # Rack middleware rejecting request bodies larger than max_bytes before form parsing.
    class RequestBodyLimiter
      DEFAULT_MAX_BYTES = 65_536

      def initialize(app, max_bytes: DEFAULT_MAX_BYTES)
        @app = app
        @max_bytes = max_bytes
      end

      def call(env)
        return payload_too_large if declared_length_exceeded?(env)

        input = env["rack.input"]
        if input
          buffered = input.read(@max_bytes + 1)
          return payload_too_large if buffered && buffered.bytesize > @max_bytes

          env["rack.input"] = StringIO.new(buffered.to_s)
        end

        @app.call(env)
      end

      private

      def declared_length_exceeded?(env)
        raw_length = env["CONTENT_LENGTH"].to_s.strip
        return false if raw_length.empty?

        Integer(raw_length, 10) > @max_bytes
      rescue ArgumentError
        false
      end

      def payload_too_large
        [413, { "content-type" => "text/plain; charset=utf-8" }, ["Request body too large."]]
      end
    end
  end
end
