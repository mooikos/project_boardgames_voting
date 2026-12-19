# frozen_string_literal: true

require_relative "../auth/types"
require_relative "../group_invitations/events_repository"
require_relative "group"

module BoardgamesVoting
  module Groups
    class Repository
      DEFAULT_LIMIT = 50
      MAX_NAME_LENGTH = 100
      USER_COLUMNS = [Sequel[:users][:id], Sequel[:users][:email], Sequel[:users][:display_name]].freeze

      def initialize(db, events_repo: GroupInvitations::EventsRepository.new(db))
        @db = db
        @events_repo = events_repo
      end

      def create(name:, creator_id:)
        cleaned_name = validate_name!(name)
        now = Time.now.utc
        group_id = insert_group_with_creator(name: cleaned_name, creator_id:, now:)
        Group.new(id: group_id, name: cleaned_name)
      end

      def rename(group_id:, name:)
        cleaned_name = validate_name!(name)
        updated = groups.where(id: group_id).update(name: cleaned_name, updated_at: Time.now.utc)
        return nil if updated.zero?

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

      def remove_member(group_id:, user_id:, actor_id: user_id)
        @db.transaction do
          deleted = memberships.where(group_id:, user_id:).delete
          return 0 if deleted.zero?

          finalize_member_removal(group_id:, user_id:, actor_id:)
          deleted
        end
      end

      private

      def validate_name!(name)
        cleaned_name = name.to_s.strip
        raise ArgumentError, "Group name cannot be blank." if cleaned_name.empty?
        if cleaned_name.length > MAX_NAME_LENGTH
          raise ArgumentError, "Group name must be at most #{MAX_NAME_LENGTH} characters."
        end

        cleaned_name
      end

      def finalize_member_removal(group_id:, user_id:, actor_id:)
        if memberships.where(group_id:).empty?
          groups.where(id: group_id).delete
        else
          action = removal_action(actor_id:, user_id:)
          @events_repo.record(group_id:, actor_id:, invitee_id: user_id, action:)
        end
      end

      def removal_action(actor_id:, user_id:)
        return "left" if actor_id == user_id

        "removed"
      end

      def groups = @db[:groups]
      def memberships = @db[:group_memberships]

      def insert_group_with_creator(name:, creator_id:, now:)
        @db.transaction do
          group_id = groups.insert(name:, created_at: now, updated_at: now)
          memberships.insert(group_id:, user_id: creator_id, joined_at: now)
          group_id
        end
      end

      def hydrate_group(row) = Group.new(id: row[:id], name: row[:name])
      def hydrate_user(row) = Auth::User.new(id: row[:id], email: row[:email], display_name: row[:display_name])
    end
  end
end
