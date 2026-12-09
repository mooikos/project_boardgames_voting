# frozen_string_literal: true

require_relative "../../config/database"

TEST_DB = BoardgamesVoting::Database.connect(env: "test")

RSpec.configure do |config|
  config.around(:each, :db) do |example|
    TEST_DB.transaction(rollback: :always, auto_savepoint: true) do
      example.run
    end
  end
end
