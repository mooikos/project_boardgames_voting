# frozen_string_literal: true

module BoardgamesVoting
  module Routes
    module UsersUnplayed
      def self.registered(app)
        app.helpers Helpers

        app.before("/users/me/unplayed") { require_login! }
        app.get("/users/me/unplayed") { users_me_unplayed_get }
        app.post("/users/me/unplayed") { users_me_unplayed_post }

        app.before("/users/me/unplayed/:boardgame_id") { require_login! }
        app.delete("/users/me/unplayed/:boardgame_id") { users_me_unplayed_delete }
      end

      module Helpers
        def users_me_unplayed_get
          @unplayed_notice = session.delete(:unplayed_notice)
          unplayed_ids = settings.users_unplayed_repo.boardgame_ids_for_user(current_user.id).to_a
          @unplayed_games = settings.boardgames_repo.find_by_ids(unplayed_ids)
          erb :"users/unplayed"
        end

        def users_me_unplayed_post
          boardgame_id = parse_boardgame_id(params[:boardgame_id])
          return render_invalid_boardgame_id unless boardgame_id
          return render_missing_boardgame unless settings.boardgames_repo.find(boardgame_id)

          mark_unplayed_and_clear_votes(boardgame_id)
          redirect "/votes/new"
        end

        def users_me_unplayed_delete
          boardgame_id = parse_boardgame_id(params[:boardgame_id])
          return render_invalid_boardgame_id unless boardgame_id

          game = settings.boardgames_repo.find(boardgame_id)
          settings.users_unplayed_repo.unmark(user_id: current_user.id, boardgame_id:)
          session[:unplayed_notice] = "#{game.name} is available for comparisons again." if game
          redirect "/users/me/unplayed"
        end

        private

        def mark_unplayed_and_clear_votes(boardgame_id)
          settings.db.transaction do
            settings.users_unplayed_repo.mark(user_id: current_user.id, boardgame_id:)
            settings.votes_repo.delete_for_voter_and_boardgame(voter_id: current_user.id, boardgame_id:)
          end
        end

        def parse_boardgame_id(raw_value)
          Integer(raw_value.to_s.strip, 10)
        rescue ArgumentError
          nil
        end

        def render_invalid_boardgame_id
          render_error(status_code: 400, title: "Invalid request", message: "A valid boardgame ID is required.")
        end

        def render_missing_boardgame
          render_error(status_code: 404, title: "Boardgame not found", message: "That boardgame could not be found.")
        end
      end
    end
  end
end
