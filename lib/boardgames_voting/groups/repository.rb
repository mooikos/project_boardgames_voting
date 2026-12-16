# frozen_string_literal: true

require_relative "../auth/types"
require_relative "group"

module BoardgamesVoting
  module Groups
    class Repository
      DEFAULT_LIMIT = 50
      MAX_NAME_LENGTH = 100
      USER_COLUMNS = [
        Sequel[:users][:id],
        Sequel[:users][:email],
        Sequel[:users][:display_name]
      ].freeze

      def initialize(db)
        @db = db
      end

      def create(name:, creator_id:)
        cleaned_name = name.to_s.strip
        raise ArgumentError, "Group name cannot be blank." if cleaned_name.empty?
        if cleaned_name.length > MAX_NAME_LENGTH
          raise ArgumentError, "Group name must be at most #{MAX_NAME_LENGTH} characters."
        end

        now = Time.now.utc
        group_id = insert_group_with_creator(name: cleaned_name, creator_id:, now:)
        Group.new(id: group_id, name: cleaned_name)
      end

      def for_user(user_id, limit: DEFAULT_LIMIT, offset: 0)
        groups
          .join(:group_memberships, group_id: :id)
          .where(Sequel[:group_memberships][:user_id] => user_id)
          .select(Sequel[:groups][:id], Sequel[:groups][:name])
          .order(Sequel[:groups][:name])
          .limit(limit, offset)
          .map { |row| hydrate_group(row) }
      end

      def find_for_member(group_id:, user_id:)
        row = groups
          .join(:group_memberships, group_id: :id)
          .where(Sequel[:groups][:id] => group_id, Sequel[:group_memberships][:user_id] => user_id)
          .select(Sequel[:groups][:id], Sequel[:groups][:name])
          .first
        return nil unless row

        hydrate_group(row)
      end

      def members(group_id)
        @db[:users]
          .join(:group_memberships, user_id: :id)
          .where(Sequel[:group_memberships][:group_id] => group_id)
          .select(*USER_COLUMNS)
          .order(Sequel[:users][:display_name], Sequel[:users][:id])
          .map { |row| hydrate_user(row) }
      end

      def member?(group_id:, user_id:)
        !memberships.where(group_id:, user_id:).empty?
      end

      def add_member(group_id:, user_id:)
        return user_id if member?(group_id:, user_id:)

        memberships.insert(group_id:, user_id:, joined_at: Time.now.utc)
        user_id
      rescue Sequel::UniqueConstraintViolation
        user_id
      end

      def remove_member(group_id:, user_id:)
        @db.transaction do
          deleted = memberships.where(group_id:, user_id:).delete
          groups.where(id: group_id).delete if deleted.positive? && memberships.where(group_id:).empty?
          deleted
        end
      end

      private

      def groups
        @db[:groups]
      end

      def memberships
        @db[:group_memberships]
      end

      def insert_group_with_creator(name:, creator_id:, now:)
        @db.transaction do
          group_id = groups.insert(name:, created_at: now, updated_at: now)
          memberships.insert(group_id:, user_id: creator_id, joined_at: now)
          group_id
        end
      end

      def hydrate_group(row)
        Group.new(id: row[:id], name: row[:name])
      end

      def hydrate_user(row)
        Auth::User.new(id: row[:id], email: row[:email], display_name: row[:display_name])
      end
    end
  end
end
