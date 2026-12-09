# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:votes) do
      primary_key :id, type: :Bignum
      foreign_key :voter_id, :users, type: :Bignum, null: false, on_delete: :cascade
      foreign_key :left_id, :boardgames, type: :Bignum, null: false, on_delete: :cascade
      foreign_key :right_id, :boardgames, type: :Bignum, null: false, on_delete: :cascade
      String :outcome, null: false
      DateTime :recorded_at, null: false

      # Prevent comparing an item against itself (left_id <> right_id)
      check { Sequel.~(left_id: Sequel[:right_id]) }
    end
  end
end
