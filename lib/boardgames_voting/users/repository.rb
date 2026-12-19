# frozen_string_literal: true

require_relative "../auth/types"

module BoardgamesVoting
  module Users
    Credentials = Data.define(:user, :password_digest)

    class Repository
      DEFAULT_SEARCH_LIMIT = 20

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

      def update_display_name(id:, display_name:)
        updated = users.where(id:).update(display_name:, updated_at: Time.now.utc)
        return nil if updated.zero?

        find(id)
      end

      def find_credentials_by_email(email)
        row = users.where(email:).first
        return nil unless row

        Credentials.new(user: build_user(row), password_digest: row[:password_digest])
      end

      def search_by_display_name(query:, exclude_user_ids: [], limit: DEFAULT_SEARCH_LIMIT)
        cleaned = query.to_s.strip
        return [] if cleaned.empty?

        dataset = display_name_matches(cleaned)
        excluded = Array(exclude_user_ids)
        dataset = dataset.exclude(id: excluded) unless excluded.empty?
        dataset.order(:display_name, :id).limit(limit).map { |row| build_user(row) }
      end

      private

      def users
        @db[:users]
      end

      def display_name_matches(cleaned_query)
        pattern = "%#{users.escape_like(cleaned_query.downcase)}%"
        users.where(Sequel.like(Sequel.function(:lower, :display_name), pattern))
      end

      def build_user(row)
        Auth::User.new(id: row[:id], email: row[:email], display_name: row[:display_name])
      end
    end
  end
end
