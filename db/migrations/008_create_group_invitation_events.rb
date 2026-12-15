# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:group_invitation_events) do
      primary_key :id, type: :Bignum
      foreign_key :group_id, :groups, type: :Bignum, null: false, on_delete: :cascade
      foreign_key :actor_id, :users, type: :Bignum, null: false, on_delete: :cascade
      foreign_key :invitee_id, :users, type: :Bignum, null: false, on_delete: :cascade
      String :action, null: false
      DateTime :occurred_at, null: false

      # Backs newest-first invitation activity history per group
      index %i[group_id occurred_at id]
    end
  end
end
