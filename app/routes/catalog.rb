# frozen_string_literal: true

module BoardgamesVoting
  module Routes
    module Catalog
      def self.registered(app)
        app.helpers Helpers

        app.before("/catalog") { require_login! if request.post? }
        app.get("/catalog") { catalog_get }
        app.post("/catalog") { catalog_post }

        app.before("/catalog/new") { require_login! }
        app.get("/catalog/new") { catalog_new_get }
      end

      module Helpers
        def catalog_get
          @games = settings.boardgames_repo.all
          erb :"catalog/index"
        end

        def catalog_new_get
          erb :"catalog/new"
        end

        def catalog_post
          bgg_id = Integer(params[:bgg_id].to_s, 10)
          redirect "/catalog" if settings.boardgames_repo.find_by_bgg_id(bgg_id)

          import_from_bgg(bgg_id)
        rescue ArgumentError
          message = "Please provide a valid numeric BoardGameGeek ID."
          render_error(status_code: 400, title: "Invalid boardgame ID", message:)
        rescue BoardgamesVoting::Bgg::Error => e
          render_bgg_unavailable(e)
        end

        private

        def render_bgg_unavailable(error)
          warn("[BoardgamesVoting] #{error.class}: #{error.message}") unless settings.test?
          message = "Could not reach BoardGameGeek right now. Please try again later."
          render_error(status_code: 502, title: "BoardGameGeek unavailable", message:)
        end

        def import_from_bgg(bgg_id)
          details = settings.bgg_client.fetch_game(bgg_id:)
          unless details
            message = "Could not find a boardgame with BGG ID #{bgg_id}."
            return render_error(status_code: 404, title: "Boardgame not found", message:)
          end

          save_boardgame(details)
          redirect "/catalog"
        end

        def save_boardgame(details)
          settings.boardgames_repo.create(
            bgg_id: details.bgg_id,
            name: details.name,
            thumbnail_url: details.thumbnail_url,
            image_url: details.image_url
          )
        end
      end
    end
  end
end
