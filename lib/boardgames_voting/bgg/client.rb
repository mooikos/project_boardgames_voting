# frozen_string_literal: true

require "net/http"
require "openssl"
require "uri"
require_relative "parser"
require_relative "types"

module BoardgamesVoting
  module Bgg
    class Client
      BASE_URL = "https://boardgamegeek.com/xmlapi2"
      USER_AGENT = "BoardgamesVoting/1.0"
      MAX_RETRIES = 3
      RETRY_DELAY_SECONDS = 1
      OPEN_TIMEOUT_SECONDS = 5
      READ_TIMEOUT_SECONDS = 10
      NETWORK_ERRORS = [
        Timeout::Error,
        SocketError,
        IOError,
        SystemCallError,
        Net::HTTPError,
        OpenSSL::SSL::SSLError
      ].freeze

      def initialize(api_token: ENV.fetch("BGG_API_TOKEN", nil), parser: Parser.new, sleeper: Kernel.method(:sleep))
        @api_token = api_token
        @parser = parser
        @sleeper = sleeper
      end

      def search(query:, exclude_expansions: true)
        hits = search_by_type(query:, type: "boardgame")
        return hits if !exclude_expansions || hits.empty?

        expansion_ids = search_by_type(query:, type: "boardgameexpansion").to_set(&:bgg_id)
        hits.reject { |hit| expansion_ids.include?(hit.bgg_id) }
      end

      def fetch_game(bgg_id:)
        uri = build_uri("/thing", id: bgg_id, type: "boardgame", stats: 1)
        @parser.parse_thing(fetch_xml(uri))
      end

      def fetch_games(bgg_ids:, batch_size: 20)
        ids = Array(bgg_ids).uniq
        return [] if ids.empty?

        batches = ids.each_slice(batch_size).to_a
        batches.each_with_index.flat_map do |batch, index|
          @sleeper.call(RETRY_DELAY_SECONDS) if index.positive?
          uri = build_uri("/thing", id: batch.join(","), type: "boardgame", stats: 1)
          @parser.parse_things(fetch_xml(uri))
        end
      end

      private

      def search_by_type(query:, type:)
        uri = build_uri("/search", query:, type:)
        @parser.parse_search(fetch_xml(uri))
      end

      def fetch_xml(uri)
        validate_token!
        (MAX_RETRIES + 1).times do |attempt|
          response = perform_get(uri)
          status = response.code.to_i
          return response.body if status == 200

          raise_for_status(response) unless status == 202 && attempt < MAX_RETRIES

          @sleeper.call(RETRY_DELAY_SECONDS)
        end
      end

      def perform_get(uri)
        request = build_request(uri)
        Net::HTTP.start(uri.host, uri.port, **http_options) { |http| http.request(request) }
      rescue *NETWORK_ERRORS => e
        raise RequestError, "BGG request failed: #{e.message}"
      end

      def build_request(uri)
        request = Net::HTTP::Get.new(uri)
        request["Authorization"] = "Bearer #{@api_token}"
        request["User-Agent"] = USER_AGENT
        request
      end

      def http_options
        { use_ssl: true, open_timeout: OPEN_TIMEOUT_SECONDS, read_timeout: READ_TIMEOUT_SECONDS }
      end

      def build_uri(path, params)
        uri = URI("#{BASE_URL}#{path}")
        uri.query = URI.encode_www_form(params)
        uri
      end

      def validate_token!
        return unless @api_token.to_s.strip.empty?

        raise ConfigurationError, "BGG_API_TOKEN is missing"
      end

      def raise_for_status(response)
        status = response.code.to_i
        case status
        when 401
          raise UnauthorizedError, "BGG API rejected the configured token (HTTP 401)"
        when 429
          raise RateLimitError, "BGG API rate limit exceeded (HTTP 429)"
        else
          raise RequestError, "BGG API returned HTTP #{status}"
        end
      end
    end
  end
end
