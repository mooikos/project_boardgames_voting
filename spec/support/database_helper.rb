# frozen_string_literal: true

require_relative "../../config/database"

TEST_DB = BoardgamesVoting::Database.connect(env: "test")

RSpec.configure do |config|
  config.after do
    TEST_DB[:signup_invite_codes].delete
    TEST_DB[:group_play_participants].delete
    TEST_DB[:group_plays].delete
    TEST_DB[:group_events].delete
    TEST_DB[:group_invitations].delete
    TEST_DB[:group_memberships].delete
    TEST_DB[:groups].delete
    TEST_DB[:users_owned].delete
    TEST_DB[:users_unplayed].delete
    TEST_DB[:votes].delete
    TEST_DB[:boardgames].delete
    TEST_DB[:users].delete
  end
end
