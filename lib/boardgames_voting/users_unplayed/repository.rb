# frozen_string_literal: true

module BoardgamesVoting
  module UsersUnplayed
    class Repository
      def initialize(db)
        @db = db
      end

      def mark(user_id:, boardgame_id:)
        return boardgame_id if marked?(user_id:, boardgame_id:)

        users_unplayed.insert(user_id:, boardgame_id:, created_at: Time.now.utc)
        boardgame_id
      rescue Sequel::UniqueConstraintViolation
        boardgame_id
      end

      def unmark(user_id:, boardgame_id:)
        users_unplayed.where(user_id:, boardgame_id:).delete
      end

      def boardgame_ids_for_user(user_id)
        users_unplayed.where(user_id:).select_map(:boardgame_id).to_set
      end

      private

      def users_unplayed
        @db[:users_unplayed]
      end

      def marked?(user_id:, boardgame_id:)
        !users_unplayed.where(user_id:, boardgame_id:).empty?
      end
    end
  end
end
