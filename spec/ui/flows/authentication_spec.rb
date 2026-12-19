# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../page_objects/sessions_new_page"
require_relative "../page_objects/users_new_page"
require_relative "../page_objects/votes_index_page"
require_relative "../page_objects/votes_new_page"

RSpec.describe "Flow: Authentication" do
  include SeleniumServer

  include_context "with sample voting app"

  let(:email) { "alex@example.test" }
  let(:password) { "bgv-local-signup-pass-7391" }

  it "allows a new user to sign up, navigate via the account menu, log out, and log back in" do
    with_browser(app) do |driver, base_url, wait|
      UiPages::UsersNewPage.new(driver:, base_url:, wait:).visit.sign_up(display_name: "Alex", email:, password:)

      votes_page = UiPages::VotesNewPage.new(driver:, base_url:, wait:)
      expect(votes_page).to be_loaded
      expect(votes_page.nav_text).to include("Alex")

      votes_page.click_account_link("My Comparisons")
      history_page = UiPages::VotesIndexPage.new(driver:, base_url:, wait:)
      expect(history_page).to be_loaded

      history_page.click_log_out
      sessions_new_page = UiPages::SessionsNewPage.new(driver:, base_url:, wait:)
      expect(sessions_new_page).to be_loaded

      sessions_new_page.log_in(email:, password:)
      expect(votes_page).to be_loaded
    end
  end

  it "supports navigating and logging out through the mobile navigation drawer" do
    with_browser(app) do |driver, base_url, wait|
      driver.manage.window.resize_to(390, 844)
      sessions_new_page = UiPages::SessionsNewPage.new(driver:, base_url:, wait:)
      sessions_new_page.visit
      sessions_new_page.log_in(email: default_user.email, password: default_user_password)

      votes_page = UiPages::VotesNewPage.new(driver:, base_url:, wait:)
      expect(votes_page).to be_loaded

      votes_page.open_mobile_menu.click_nav("My Comparisons")
      history_page = UiPages::VotesIndexPage.new(driver:, base_url:, wait:)
      expect(history_page).to be_loaded

      history_page.open_mobile_menu.click_log_out
      expect(sessions_new_page).to be_loaded
    end
  end
end
