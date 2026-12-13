# frozen_string_literal: true

require_relative "../support/selenium_server"
require_relative "pages/sessions_new_page"
require_relative "pages/votes_new_page"

RSpec.describe "Votes UI" do
  include SeleniumServer

  include_context "with sample voting app"

  def log_in_default_user(driver:, base_url:, wait:)
    sessions_new_page = UiPages::SessionsNewPage.new(driver:, base_url:, wait:)
    sessions_new_page.visit
    sessions_new_page.log_in(email: default_user.email, password: default_user_password)
  end

  it "records the preference and shows completion when clicking the last pair" do
    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      votes_page = UiPages::VotesNewPage.new(driver:, base_url:, wait:)
      expect(votes_page).to be_loaded
      votes_page.choose(wingspan.name)

      expect(votes_page).to be_completed
      expect(votes_page.current_url).to end_with(UiPages::VotesNewPage::PATH)
    end
  end

  it "navigates to /rankings when clicking My Rankings" do
    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      votes_page = UiPages::VotesNewPage.new(driver:, base_url:, wait:)
      expect(votes_page).to be_loaded
      rankings_page = votes_page.go_to_rankings

      expect(rankings_page).to be_loaded
    end
  end
end
