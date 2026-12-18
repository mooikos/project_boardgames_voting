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
        app.delete("/users/me/owned/:boardgame_id") { users_me_owned_delete }
      end

      module Helpers
        def users_me_owned_post
          boardgame_id = parse_positive_int(params[:boardgame_id])
          return render_invalid_owned_boardgame_id unless boardgame_id
          return render_missing_owned_boardgame unless settings.boardgames_repo.find(boardgame_id)

          settings.users_owned_repo.mark(user_id: current_user.id, boardgame_id:)
          redirect catalog_redirect_path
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

        def render_invalid_owned_boardgame_id
          render_error(status_code: 400, title: "Invalid request", message: "A valid boardgame ID is required.")
        end

        def render_missing_owned_boardgame
          render_error(status_code: 404, title: "Boardgame not found", message: "That boardgame could not be found.")
        end
      end
    end
  end
end
