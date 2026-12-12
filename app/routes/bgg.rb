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

          hits = settings.bgg_client.search(query:)
          JSON.generate(results: serialize_bgg_hits(hits))
        rescue BoardgamesVoting::Bgg::Error => e
          render_bgg_search_unavailable(e)
        end

        private

        def render_bgg_search_unavailable(error)
          warn("[BoardgamesVoting] #{error.class}: #{error.message}") unless settings.test?
          status 502
          JSON.generate(error: "BoardGameGeek is temporarily unavailable.")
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
