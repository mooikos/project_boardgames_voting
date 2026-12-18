# frozen_string_literal: true

Sequel.migration do
  change do
    # Generalize invitation activity log to track both invitation and membership events
    rename_table(:group_invitation_events, :group_events)

    # Rename invitee_id so membership events (left/removed) use an accurate target column
    alter_table(:group_events) do
      rename_column :invitee_id, :target_user_id
    end
  end
end
