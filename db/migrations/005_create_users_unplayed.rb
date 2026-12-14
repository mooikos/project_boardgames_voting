# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:users_unplayed) do
      primary_key :id, type: :Bignum
      foreign_key :user_id, :users, type: :Bignum, null: false, on_delete: :cascade
      foreign_key :boardgame_id, :boardgames, type: :Bignum, null: false, on_delete: :cascade
      DateTime :created_at, null: false

      # Prevent duplicate entries per user and boardgame; also backs WHERE user_id = ? lookups
      unique %i[user_id boardgame_id]
    end
  end
end
