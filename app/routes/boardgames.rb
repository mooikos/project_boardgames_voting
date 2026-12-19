# frozen_string_literal: true

require "uri"

module BoardgamesVoting
  module Routes
    module Boardgames
      def self.registered(app)
        app.helpers Helpers

        app.before("/boardgames") { require_login! if request.post? }
        app.get("/boardgames") { boardgames_get }
        app.post("/boardgames") { boardgames_post }

        app.before("/boardgames/new") { require_login! }
        app.get("/boardgames/new") { boardgames_new_get }
      end

      module Helpers
        PAGE_SIZE = BoardgamesVoting::Boardgames::Repository::DEFAULT_LIMIT
        EXPANSION_PLAYER_PRESETS = [2, 3, 4, 5, 6, 7, 8, 9, 10, 12].freeze

        def boardgames_get
          assign_ownership_context
          assign_boardgames_page
          erb :"boardgames/index"
        end

        def boardgames_page_path(page_number)
          query = { page: page_number }
          query[:owned_only] = "1" if @owned_only
          "/boardgames?#{URI.encode_www_form(query)}"
        end

        def expansion_player_options(game, current_override: nil)
          base_max = game.max_players || 1
          options = EXPANSION_PLAYER_PRESETS.select { |count| count > base_max }
          options << current_override if current_override && current_override > base_max
          options.uniq.sort
        end

        def boardgames_new_get
          erb :"boardgames/new"
        end

        def boardgames_post
          bgg_id = Integer(params[:bgg_id].to_s, 10)
          redirect "/boardgames" if settings.boardgames_repo.find_by_bgg_id(bgg_id)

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
          redirect "/boardgames"
        end

        def save_boardgame(details)
          settings.boardgames_repo.create(
            bgg_id: details.bgg_id,
            name: details.name,
            thumbnail_url: details.thumbnail_url,
            image_url: details.image_url,
            metadata: details.metadata
          )
        end

        def assign_ownership_context
          if current_user
            @owned_ids = settings.users_owned_repo.boardgame_ids_for_user(current_user.id)
            @expanded_max_players = settings.users_owned_repo.expanded_max_players_for_user(current_user.id)
            @owned_only = params[:owned_only] == "1"
          else
            @owned_ids = Set.new
            @expanded_max_players = {}
            @owned_only = false
          end
          @owned_count = @owned_ids.size
        end

        def assign_boardgames_page
          @total_count = catalog_total_count
          @total_pages = [(@total_count.to_f / PAGE_SIZE).ceil, 1].max
          @page = clamp_catalog_page(parse_positive_int(params[:page]) || 1, @total_pages)
          @games = fetch_catalog_games(offset: (@page - 1) * PAGE_SIZE)
        end

        def catalog_total_count
          if @owned_only
            @owned_count
          else
            settings.boardgames_repo.count
          end
        end

        def fetch_catalog_games(offset:)
          if @owned_only
            settings.boardgames_repo.find_by_ids(@owned_ids, limit: PAGE_SIZE, offset:)
          else
            settings.boardgames_repo.all(limit: PAGE_SIZE, offset:)
          end
        end

        def clamp_catalog_page(requested_page, total_pages)
          return total_pages if requested_page > total_pages

          requested_page
        end
      end
    end
  end
end
