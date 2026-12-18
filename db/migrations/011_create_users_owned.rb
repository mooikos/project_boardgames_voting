# frozen_string_literal: true

Sequel.migration do
  change do
    # Tracks which catalog boardgames each user physically owns (used strictly for filtering)
    create_table(:users_owned) do
      primary_key :id, type: :Bignum
      foreign_key :user_id, :users, type: :Bignum, null: false, on_delete: :cascade
      foreign_key :boardgame_id, :boardgames, type: :Bignum, null: false, on_delete: :cascade
      DateTime :created_at, null: false

      # Prevent duplicate ownership rows per user & game; leftmost user_id also backs per-user and group lookups
      unique %i[user_id boardgame_id]
    end
  end
end
