# frozen_string_literal: true

require_relative "../support/selenium_server"
require_relative "pages/login_page"
require_relative "pages/vote_page"

RSpec.describe "Vote UI" do
  include SeleniumServer

  include_context "with sample voting app"

  def log_in_default_user(driver:, base_url:, wait:)
    login_page = UiPages::LoginPage.new(driver:, base_url:, wait:)
    login_page.visit
    login_page.log_in(email: default_user.email, password: default_user_password)
  end

  it "records the preference and shows completion when clicking the last pair" do
    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      vote_page = UiPages::VotePage.new(driver:, base_url:, wait:)
      expect(vote_page).to be_loaded
      vote_page.choose(wingspan.name)

      expect(vote_page).to be_completed
      expect(vote_page.current_url).to end_with(UiPages::VotePage::PATH)
    end
  end

  it "navigates to /rankings when clicking My Rankings" do
    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      vote_page = UiPages::VotePage.new(driver:, base_url:, wait:)
      expect(vote_page).to be_loaded
      rankings_page = vote_page.go_to_rankings

      expect(rankings_page).to be_loaded
    end
  end
end
