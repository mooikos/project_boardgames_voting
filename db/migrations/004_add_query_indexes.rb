# frozen_string_literal: true

Sequel.migration do
  change do
    alter_table(:votes) do
      add_index :voter_id
    end

    alter_table(:boardgames) do
      add_index :name
    end
  end
end
