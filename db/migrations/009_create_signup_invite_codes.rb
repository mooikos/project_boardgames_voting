# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:signup_invite_codes) do
      primary_key :id, type: :Bignum
      # Store SHA-256 hex digest of normalized invite code; unique index backs atomic lookup & claim
      String :code_digest, null: false, unique: true
      foreign_key :used_by_user_id, :users, type: :Bignum, null: true, on_delete: :set_null
      DateTime :used_at, null: true
      DateTime :created_at, null: false
    end
  end
end
