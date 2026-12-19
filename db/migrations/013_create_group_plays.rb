# frozen_string_literal: true

Sequel.migration do
  change do
    # Persists logged boardgame play sessions for a group so the recommender can
    # rotate less-recently-played games alongside member preferences.
    create_table(:group_plays) do
      primary_key :id, type: :Bignum
      foreign_key :group_id, :groups, type: :Bignum, null: false, on_delete: :cascade
      foreign_key :boardgame_id, :boardgames, type: :Bignum, null: false, on_delete: :cascade
      foreign_key :recorded_by_user_id, :users, type: :Bignum, null: true, on_delete: :set_null
      Date :played_on, null: false
      String :notes, null: true
      DateTime :created_at, null: false

      # Supports newest-first paginated play logs and recency lookups per group
      index %i[group_id played_on id], name: :group_plays_group_played_idx
    end

    # Tracks which group members participated in each logged play session
    create_table(:group_play_participants) do
      primary_key :id, type: :Bignum
      foreign_key :group_play_id, :group_plays, type: :Bignum, null: false, on_delete: :cascade
      foreign_key :user_id, :users, type: :Bignum, null: false, on_delete: :cascade

      # Prevent duplicate participant rows for the same play session
      unique %i[group_play_id user_id], name: :group_play_participants_unique_idx
    end
  end
end
