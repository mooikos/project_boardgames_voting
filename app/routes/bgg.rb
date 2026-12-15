# frozen_string_literal: true

require "json"

module BoardgamesVoting
  module Routes
    module Bgg
      def self.registered(app)
        app.helpers Helpers

        app.before("/bgg/search") { require_login!(json: true) }
        app.get("/bgg/search") { bgg_search_get }
      end

      module Helpers
        def bgg_search_get
          content_type :json
          query = params[:query].to_s.strip
          return JSON.generate(results: []) if query.empty?

          execute_bgg_search(query)
        rescue ArgumentError => e
          render_bgg_search_error(400, e.message)
        rescue BoardgamesVoting::Bgg::Error => e
          render_bgg_search_unavailable(e)
        end

        private

        def execute_bgg_search(query)
          year_range = parse_year_range
          return render_rate_limited unless settings.bgg_rate_limiter.allow?(current_user.id)

          hits = settings.bgg_client.search(query:, exclude_expansions: exclude_expansions_param?)
          JSON.generate(results: serialize_bgg_hits(filter_hits_by_year(hits, year_range)))
        end

        def render_rate_limited
          headers["Retry-After"] = settings.bgg_rate_limiter.retry_after_seconds(current_user.id).to_s
          render_bgg_search_error(429, "Too many searches right now. Please wait a moment and try again.")
        end

        def exclude_expansions_param?
          params[:exclude_expansions] != "false"
        end

        def parse_year_range
          min_year = parse_optional_year(params[:min_year], "minimum")
          max_year = parse_optional_year(params[:max_year], "maximum")
          if min_year && max_year && min_year > max_year
            raise ArgumentError, "Minimum release year cannot be greater than maximum release year."
          end

          { min_year:, max_year: }
        end

        def parse_optional_year(raw_value, label)
          trimmed = raw_value.to_s.strip
          return nil if trimmed.empty?

          Integer(trimmed, 10)
        rescue ArgumentError
          raise ArgumentError, "Invalid #{label} release year."
        end

        def filter_hits_by_year(hits, year_range)
          min_year = year_range[:min_year]
          max_year = year_range[:max_year]
          return hits unless min_year || max_year

          hits.select { |hit| year_in_range?(hit.year_published, min_year:, max_year:) }
        end

        def year_in_range?(year_published, min_year:, max_year:)
          return false unless year_published
          return false if min_year && year_published < min_year
          return false if max_year && year_published > max_year

          true
        end

        def render_bgg_search_error(status_code, message)
          status status_code
          JSON.generate(error: message)
        end

        def render_bgg_search_unavailable(error)
          warn("[BoardgamesVoting] #{error.class}: #{error.message}") unless settings.test?
          render_bgg_search_error(502, "BoardGameGeek is temporarily unavailable.")
        end

        def serialize_bgg_hits(hits)
          existing_ids = settings.boardgames_repo.filter_existing_bgg_ids(hits.map(&:bgg_id))
          hits.map do |hit|
            {
              bgg_id: hit.bgg_id,
              name: hit.name,
              year_published: hit.year_published,
              bgg_url: hit.bgg_url,
              in_catalog: existing_ids.include?(hit.bgg_id)
            }
          end
        end
      end
    end
  end
end
