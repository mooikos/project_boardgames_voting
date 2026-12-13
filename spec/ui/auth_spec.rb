# frozen_string_literal: true

require_relative "../support/selenium_server"
require_relative "pages/login_page"
require_relative "pages/signup_page"
require_relative "pages/votes_new_page"

RSpec.describe "Auth UI" do
  include SeleniumServer

  include_context "with sample voting app"

  let(:email) { "alex@example.test" }
  let(:password) { "secret1234" }

  it "allows a new user to sign up, log out, and log back in" do
    with_browser(app) do |driver, base_url, wait|
      signup_page = UiPages::SignupPage.new(driver:, base_url:, wait:)
      signup_page.visit
      signup_page.sign_up(display_name: "Alex", email:, password:)

      votes_page = UiPages::VotesNewPage.new(driver:, base_url:, wait:)
      expect(votes_page).to be_loaded
      expect(votes_page.nav_text).to include("Signed in as Alex")

      votes_page.click_log_out
      login_page = UiPages::LoginPage.new(driver:, base_url:, wait:)
      expect(login_page).to be_loaded

      login_page.log_in(email:, password:)
      expect(votes_page).to be_loaded
    end
  end

  it "redirects signed-out visitors from /votes/new to /login" do
    with_browser(app) do |driver, base_url, wait|
      votes_page = UiPages::VotesNewPage.new(driver:, base_url:, wait:)
      votes_page.visit
      login_page = UiPages::LoginPage.new(driver:, base_url:, wait:)

      expect(login_page).to be_loaded
    end
  end

  it "shows an error message on /login when credentials are invalid" do
    with_browser(app) do |driver, base_url, wait|
      login_page = UiPages::LoginPage.new(driver:, base_url:, wait:)
      login_page.visit
      login_page.log_in(email: "unknown@example.test", password: "wrong-password")

      expect(login_page.error_message).to eq("Invalid email or password.")
    end
  end
end
