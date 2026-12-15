# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/votes_new_page"

RSpec.describe "Flow: Voting to Rankings" do
  include SeleniumServer
  include UiLoginHelper

  include_context "with sample voting app"

  it "navigates from /votes/new to /rankings after recording a comparison" do
    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      votes_page = UiPages::VotesNewPage.new(driver:, base_url:, wait:)
      votes_page.choose(wingspan.name)
      expect(votes_page).to be_completed

      rankings_page = votes_page.go_to_rankings
      expect(rankings_page).to be_loaded
      expect(rankings_page.entries.first).to include(wingspan.name, "score: 1")
    end
  end
end
