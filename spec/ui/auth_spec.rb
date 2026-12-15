# frozen_string_literal: true

require_relative "../support/selenium_server"
require_relative "page_objects/sessions_new_page"
require_relative "page_objects/users_new_page"
require_relative "page_objects/votes_new_page"

RSpec.describe "Auth UI" do
  include SeleniumServer

  include_context "with sample voting app"

  let(:email) { "alex@example.test" }
  let(:password) { "secret1234" }

  it "allows a new user to sign up, log out, and log back in" do
    with_browser(app) do |driver, base_url, wait|
      users_new_page = UiPages::UsersNewPage.new(driver:, base_url:, wait:)
      users_new_page.visit
      users_new_page.sign_up(display_name: "Alex", email:, password:)

      votes_page = UiPages::VotesNewPage.new(driver:, base_url:, wait:)
      expect(votes_page).to be_loaded
      expect(votes_page.nav_text).to include("Signed in as Alex")

      votes_page.click_log_out
      sessions_new_page = UiPages::SessionsNewPage.new(driver:, base_url:, wait:)
      expect(sessions_new_page).to be_loaded

      sessions_new_page.log_in(email:, password:)
      expect(votes_page).to be_loaded
    end
  end

  it "redirects signed-out visitors from /votes/new to /sessions/new" do
    with_browser(app) do |driver, base_url, wait|
      votes_page = UiPages::VotesNewPage.new(driver:, base_url:, wait:)
      votes_page.visit
      sessions_new_page = UiPages::SessionsNewPage.new(driver:, base_url:, wait:)

      expect(sessions_new_page).to be_loaded
    end
  end

  it "shows an error message on /sessions/new when credentials are invalid" do
    with_browser(app) do |driver, base_url, wait|
      sessions_new_page = UiPages::SessionsNewPage.new(driver:, base_url:, wait:)
      sessions_new_page.visit
      sessions_new_page.log_in(email: "unknown@example.test", password: "wrong-password")

      expect(sessions_new_page.error_message).to eq("Invalid email or password.")
    end
  end
end
