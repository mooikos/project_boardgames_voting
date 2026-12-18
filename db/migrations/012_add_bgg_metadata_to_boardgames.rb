# frozen_string_literal: true

Sequel.migration do
  change do
    # Cache BGG gameplay metadata (players, duration, complexity weight) for rankings & recommender filtering
    alter_table(:boardgames) do
      add_column :min_players, Integer
      add_column :max_players, Integer
      add_column :min_playtime, Integer
      add_column :max_playtime, Integer
      add_column :complexity, Float
    end
  end
end
