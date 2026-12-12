# frozen_string_literal: true

require_relative "../auth/types"

module BoardgamesVoting
  module Users
    Credentials = Data.define(:user, :password_digest)

    class Repository
      def initialize(db)
        @db = db
      end

      def create(email:, password_digest:, display_name:)
        now = Time.now.utc
        id = users.insert(
          email:,
          password_digest:,
          display_name:,
          created_at: now,
          updated_at: now
        )
        Auth::User.new(id:, email:, display_name:)
      end

      def find(id)
        row = users.where(id:).first
        return nil unless row

        build_user(row)
      end

      def find_credentials_by_email(email)
        row = users.where(email:).first
        return nil unless row

        Credentials.new(user: build_user(row), password_digest: row[:password_digest])
      end

      private

      def users
        @db[:users]
      end

      def build_user(row)
        Auth::User.new(id: row[:id], email: row[:email], display_name: row[:display_name])
      end
    end
  end
end
