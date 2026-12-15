# frozen_string_literal: true

module BoardgamesVoting
  module GroupInvitations
    InvitationEvent = Data.define(
      :id,
      :group_id,
      :actor_id,
      :actor_name,
      :invitee_id,
      :invitee_name,
      :action,
      :occurred_at
    )

    class EventsRepository
      ACTIONS = %w[invited accepted declined canceled].freeze
      DEFAULT_LIMIT = 20
      EVENT_COLUMNS = [
        Sequel[:group_invitation_events][:id],
        Sequel[:group_invitation_events][:group_id],
        Sequel[:group_invitation_events][:actor_id],
        Sequel[:actors][:display_name].as(:actor_name),
        Sequel[:group_invitation_events][:invitee_id],
        Sequel[:invitees][:display_name].as(:invitee_name),
        Sequel[:group_invitation_events][:action],
        Sequel[:group_invitation_events][:occurred_at]
      ].freeze

      def initialize(db)
        @db = db
      end

      def record(group_id:, actor_id:, invitee_id:, action:, occurred_at: Time.now.utc)
        action_name = action.to_s
        raise ArgumentError, "Unknown invitation action: #{action_name}" unless ACTIONS.include?(action_name)

        events.insert(group_id:, actor_id:, invitee_id:, action: action_name, occurred_at:)
      end

      def for_group(group_id, limit: DEFAULT_LIMIT, offset: 0)
        joined_events
          .where(Sequel[:group_invitation_events][:group_id] => group_id)
          .order(
            Sequel.desc(Sequel[:group_invitation_events][:occurred_at]),
            Sequel.desc(Sequel[:group_invitation_events][:id])
          )
          .limit(limit, offset)
          .map { |row| hydrate(row) }
      end

      private

      def events
        @db[:group_invitation_events]
      end

      def joined_events
        events
          .join(Sequel.as(:users, :actors), id: Sequel[:group_invitation_events][:actor_id])
          .join(Sequel.as(:users, :invitees), id: Sequel[:group_invitation_events][:invitee_id])
          .select(*EVENT_COLUMNS)
      end

      def hydrate(row)
        InvitationEvent.new(
          id: row[:id], group_id: row[:group_id],
          actor_id: row[:actor_id], actor_name: row[:actor_name],
          invitee_id: row[:invitee_id], invitee_name: row[:invitee_name],
          action: row[:action], occurred_at: row[:occurred_at]
        )
      end
    end
  end
end
