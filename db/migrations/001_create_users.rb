# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:users) do
      primary_key :id, type: :Bignum
      String :email, null: false, unique: true
      String :password_digest, null: false
      String :display_name, null: false
      column :created_at, "timestamptz", null: false
      column :updated_at, "timestamptz", null: false
    end
  end
end
