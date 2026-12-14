# frozen_string_literal: true

Sequel.migration do
  up do
    alter_table(:votes) do
      # Replace single-column voter_id index with composite index covering both
      # per-voter lookups (leftmost voter_id) and newest-first /votes pagination
      add_index %i[voter_id recorded_at id]
      drop_index :voter_id
    end
  end

  down do
    alter_table(:votes) do
      add_index :voter_id
      drop_index %i[voter_id recorded_at id]
    end
  end
end
