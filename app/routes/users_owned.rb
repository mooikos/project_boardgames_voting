# frozen_string_literal: true

require "uri"

module BoardgamesVoting
  module Routes
    module UsersOwned
      def self.registered(app)
        app.helpers Helpers

        app.before("/users/me/owned") { require_login! }
        app.post("/users/me/owned") { users_me_owned_post }

        app.before("/users/me/owned/:boardgame_id") { require_login! }
        app.patch("/users/me/owned/:boardgame_id") { users_me_owned_patch }
        app.delete("/users/me/owned/:boardgame_id") { users_me_owned_delete }
      end

      module Helpers
        MAX_EXPANDED_PLAYERS = 99

        def users_me_owned_post
          boardgame_id = parse_positive_int(params[:boardgame_id])
          return render_invalid_owned_boardgame_id unless boardgame_id
          return render_missing_owned_boardgame unless settings.boardgames_repo.find(boardgame_id)

          settings.users_owned_repo.mark(user_id: current_user.id, boardgame_id:)
          redirect catalog_redirect_path
        end

        def users_me_owned_patch
          boardgame_id = parse_positive_int(params[:boardgame_id])
          return render_invalid_owned_boardgame_id unless boardgame_id

          expanded_max_players = parse_optional_max_players(params[:expanded_max_players])
          return render_invalid_expanded_players if expanded_max_players == :invalid

          apply_expanded_max_players(boardgame_id:, expanded_max_players:)
        end

        def users_me_owned_delete
          boardgame_id = parse_positive_int(params[:boardgame_id])
          return render_invalid_owned_boardgame_id unless boardgame_id

          settings.users_owned_repo.unmark(user_id: current_user.id, boardgame_id:)
          redirect catalog_redirect_path
        end

        private

        def catalog_redirect_path
          query = {}
          page = parse_positive_int(params[:page])
          query[:page] = page if page && page > 1
          query[:owned_only] = "1" if params[:owned_only] == "1"
          return "/boardgames" if query.empty?

          "/boardgames?#{URI.encode_www_form(query)}"
        end

        def apply_expanded_max_players(boardgame_id:, expanded_max_players:)
          updated = settings.users_owned_repo.update_expanded_max_players(
            user_id: current_user.id, boardgame_id:, expanded_max_players:
          )
          return render_missing_owned_boardgame if updated.zero?

          redirect catalog_redirect_path
        end

        def parse_optional_max_players(raw_value)
          stripped = raw_value.to_s.strip
          return nil if stripped.empty?

          parsed = parse_positive_int(stripped)
          return parsed if parsed && parsed <= MAX_EXPANDED_PLAYERS

          :invalid
        end

        def render_invalid_owned_boardgame_id
          render_error(status_code: 400, title: "Invalid request", message: "A valid boardgame ID is required.")
        end

        def render_invalid_expanded_players
          render_error(status_code: 400, title: "Invalid player count",
                       message: "Expanded max players must be between 1 and #{MAX_EXPANDED_PLAYERS}.")
        end

        def render_missing_owned_boardgame
          render_error(status_code: 404, title: "Boardgame not found", message: "That boardgame could not be found.")
        end
      end
    end
  end
end
