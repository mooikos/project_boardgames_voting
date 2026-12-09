# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:boardgames) do
      primary_key :id, type: :Bignum
      Bignum :bgg_id, null: false, unique: true
      String :name, null: false
      String :thumbnail_url
      String :image_url
      column :created_at, "timestamptz", null: false
      column :updated_at, "timestamptz", null: false
    end
  end
end
