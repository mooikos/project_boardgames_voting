# frozen_string_literal: true

require_relative "events_repository"
require_relative "invitation"

module BoardgamesVoting
  module GroupInvitations
    INVITATION_COLUMNS = [
      Sequel[:group_invitations][:id],
      Sequel[:group_invitations][:group_id],
      Sequel[:groups][:name].as(:group_name),
      Sequel[:group_invitations][:inviter_id],
      Sequel[:inviters][:display_name].as(:inviter_name),
      Sequel[:group_invitations][:invitee_id],
      Sequel[:invitees][:display_name].as(:invitee_name),
      Sequel[:group_invitations][:created_at]
    ].freeze

    class Repository
      DEFAULT_LIMIT = 50

      def initialize(db, events_repo: EventsRepository.new(db))
        @db = db
        @events_repo = events_repo
      end

      def invite(group_id:, inviter_id:, invitee_id:)
        @db.transaction do
          existing_id = find_id(group_id:, invitee_id:)
          return existing_id if existing_id

          now = Time.now.utc
          id = invitations.insert(group_id:, inviter_id:, invitee_id:, created_at: now)
          @events_repo.record(group_id:, actor_id: inviter_id, invitee_id:, action: "invited", occurred_at: now)
          id
        end
      rescue Sequel::UniqueConstraintViolation
        find_id(group_id:, invitee_id:)
      end

      def for_group(group_id, limit: DEFAULT_LIMIT, offset: 0)
        list_by(column: :group_id, value: group_id, limit:, offset:)
      end

      def for_invitee(invitee_id, limit: DEFAULT_LIMIT, offset: 0)
        list_by(column: :invitee_id, value: invitee_id, limit:, offset:)
      end

      def count_for_invitee(invitee_id)
        invitations.where(invitee_id:).count
      end

      def invited_user_ids_for_group(group_id)
        invitations.where(group_id:).select_map(:invitee_id).to_set
      end

      def accept(group_id:, invitee_id:)
        @db.transaction do
          deleted = invitations.where(group_id:, invitee_id:).delete
          return false if deleted.zero?

          insert_membership(group_id:, user_id: invitee_id)
          @events_repo.record(group_id:, actor_id: invitee_id, invitee_id:, action: "accepted")
          true
        end
      end

      def delete_for_group(id:, group_id:, actor_id:)
        delete_and_log(filter: { id:, group_id: }, actor_id:, action: "canceled")
      end

      def delete_for_invitee(id:, invitee_id:)
        delete_and_log(filter: { id:, invitee_id: }, actor_id: invitee_id, action: "declined")
      end

      def events_for_group(group_id, limit: EventsRepository::DEFAULT_LIMIT, offset: 0)
        @events_repo.for_group(group_id, limit:, offset:)
      end

      private

      def delete_and_log(filter:, actor_id:, action:)
        @db.transaction do
          row = invitations.where(filter).first
          return 0 unless row

          deleted = invitations.where(id: row[:id]).delete
          if deleted.positive?
            @events_repo.record(group_id: row[:group_id], actor_id:, invitee_id: row[:invitee_id], action:)
          end
          deleted
        end
      end

      def invitations
        @db[:group_invitations]
      end

      def memberships
        @db[:group_memberships]
      end

      def find_id(group_id:, invitee_id:)
        invitations.where(group_id:, invitee_id:).get(:id)
      end

      def insert_membership(group_id:, user_id:)
        return unless memberships.where(group_id:, user_id:).empty?

        memberships.insert(group_id:, user_id:, joined_at: Time.now.utc)
      rescue Sequel::UniqueConstraintViolation
        nil
      end

      def list_by(column:, value:, limit:, offset:)
        joined_invitations
          .where(Sequel[:group_invitations][column] => value)
          .order(Sequel.desc(Sequel[:group_invitations][:created_at]), Sequel.desc(Sequel[:group_invitations][:id]))
          .limit(limit, offset)
          .map { |row| hydrate(row) }
      end

      def joined_invitations
        invitations
          .join(:groups, id: :group_id)
          .join(Sequel.as(:users, :inviters), id: Sequel[:group_invitations][:inviter_id])
          .join(Sequel.as(:users, :invitees), id: Sequel[:group_invitations][:invitee_id])
          .select(*INVITATION_COLUMNS)
      end

      def hydrate(row)
        Invitation.new(
          id: row[:id], group_id: row[:group_id], group_name: row[:group_name],
          inviter_id: row[:inviter_id], inviter_name: row[:inviter_name],
          invitee_id: row[:invitee_id], invitee_name: row[:invitee_name],
          created_at: row[:created_at]
        )
      end
    end
  end
end
