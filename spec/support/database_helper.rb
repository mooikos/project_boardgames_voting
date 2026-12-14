# frozen_string_literal: true

require_relative "../../config/database"

TEST_DB = BoardgamesVoting::Database.connect(env: "test")

RSpec.configure do |config|
  config.after do
    TEST_DB[:users_unplayed].delete
    TEST_DB[:votes].delete
    TEST_DB[:boardgames].delete
    TEST_DB[:users].delete
  end
end
