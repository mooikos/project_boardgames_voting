# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:groups) do
      primary_key :id, type: :Bignum
      String :name, null: false
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end

    create_table(:group_memberships) do
      primary_key :id, type: :Bignum
      foreign_key :group_id, :groups, type: :Bignum, null: false, on_delete: :cascade
      foreign_key :user_id, :users, type: :Bignum, null: false, on_delete: :cascade
      DateTime :joined_at, null: false

      # Prevent duplicate memberships; leftmost group_id also backs per-group member lookups
      unique %i[group_id user_id]
      # Backs listing the signed-in user's groups (GET /groups)
      index :user_id
    end

    create_table(:group_invitations) do
      primary_key :id, type: :Bignum
      foreign_key :group_id, :groups, type: :Bignum, null: false, on_delete: :cascade
      foreign_key :inviter_id, :users, type: :Bignum, null: false, on_delete: :cascade
      foreign_key :invitee_id, :users, type: :Bignum, null: false, on_delete: :cascade
      DateTime :created_at, null: false

      # Prevent duplicate pending invitations; leftmost group_id also backs per-group outgoing invites
      unique %i[group_id invitee_id]
      # Backs the signed-in user's incoming invitations inbox (GET /users/me/group_invitations)
      index :invitee_id
    end
  end
end
