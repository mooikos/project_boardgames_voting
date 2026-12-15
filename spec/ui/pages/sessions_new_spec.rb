# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../page_objects/sessions_new_page"
require_relative "../page_objects/votes_new_page"

RSpec.describe "Page: /sessions/new" do
  include SeleniumServer

  include_context "with sample voting app"

  it "shows an error message when credentials are invalid" do
    with_browser(app) do |driver, base_url, wait|
      sessions_new_page = UiPages::SessionsNewPage.new(driver:, base_url:, wait:)
      sessions_new_page.visit
      expect(sessions_new_page).to be_loaded

      sessions_new_page.log_in(email: "unknown@example.test", password: "wrong-password")

      expect(sessions_new_page.error_message).to eq("Invalid email or password.")
    end
  end

  it "is the landing page when signed-out visitors open a protected route" do
    with_browser(app) do |driver, base_url, wait|
      votes_page = UiPages::VotesNewPage.new(driver:, base_url:, wait:)
      votes_page.visit
      sessions_new_page = UiPages::SessionsNewPage.new(driver:, base_url:, wait:)

      expect(sessions_new_page).to be_loaded
    end
  end
end
