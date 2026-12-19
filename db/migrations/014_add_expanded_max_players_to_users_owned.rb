# frozen_string_literal: true

Sequel.migration do
  change do
    # Allows each game owner to record a higher max player count when they own
    # an expansion (e.g., 7 Wonders or Bang! up to 8, It's a Wonderful World up to 7).
    alter_table(:users_owned) do
      add_column :expanded_max_players, Integer, null: true
    end
  end
end
