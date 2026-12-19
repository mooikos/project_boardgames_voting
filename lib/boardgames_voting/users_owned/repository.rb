# frozen_string_literal: true

module BoardgamesVoting
  module UsersOwned
    class Repository
      def initialize(db)
        @db = db
      end

      def mark(user_id:, boardgame_id:)
        return boardgame_id if marked?(user_id:, boardgame_id:)

        users_owned.insert(user_id:, boardgame_id:, created_at: Time.now.utc)
        boardgame_id
      rescue Sequel::UniqueConstraintViolation
        boardgame_id
      end

      def unmark(user_id:, boardgame_id:)
        users_owned.where(user_id:, boardgame_id:).delete
      end

      def update_expanded_max_players(user_id:, boardgame_id:, expanded_max_players:)
        users_owned.where(user_id:, boardgame_id:).update(expanded_max_players:)
      end

      def boardgame_ids_for_user(user_id)
        users_owned.where(user_id:).select_map(:boardgame_id).to_set
      end

      def expanded_max_players_for_user(user_id)
        users_owned
          .where(user_id:)
          .exclude(expanded_max_players: nil)
          .select_hash(:boardgame_id, :expanded_max_players)
      end

      def boardgame_ids_for_users(user_ids)
        ids = Array(user_ids).uniq
        return Set.new if ids.empty?

        users_owned.where(user_id: ids).distinct.select_map(:boardgame_id).to_set
      end

      def max_expanded_players_for_users(user_ids)
        ids = Array(user_ids).uniq
        return {} if ids.empty?

        users_owned
          .where(user_id: ids)
          .exclude(expanded_max_players: nil)
          .group(:boardgame_id)
          .select(:boardgame_id, Sequel.function(:max, :expanded_max_players).as(:max_players))
          .to_h { |row| [row[:boardgame_id], row[:max_players]] }
      end

      private

      def users_owned
        @db[:users_owned]
      end

      def marked?(user_id:, boardgame_id:)
        !users_owned.where(user_id:, boardgame_id:).empty?
      end
    end
  end
end
