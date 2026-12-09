# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:votes) do
      primary_key :id, type: :Bignum
      foreign_key :voter_id, :users, type: :Bignum, null: false, on_delete: :cascade
      foreign_key :left_id, :boardgames, type: :Bignum, null: false, on_delete: :cascade
      foreign_key :right_id, :boardgames, type: :Bignum, null: false, on_delete: :cascade
      String :outcome, null: false
      column :recorded_at, "timestamptz", null: false

      check(Sequel.lit("left_id <> right_id"))
    end
  end
end
