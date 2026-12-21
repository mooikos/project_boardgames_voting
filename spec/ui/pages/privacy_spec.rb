# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../page_objects/privacy_page"

RSpec.describe "Page: /privacy" do
  include SeleniumServer

  include_context "with sample voting app"

  it "is reachable from the global footer while signed out" do
    with_browser(app) do |driver, base_url, wait|
      driver.navigate.to("#{base_url}/")
      privacy_page = UiPages::PrivacyPage.new(driver:, base_url:, wait:)

      privacy_page.click_footer_link("Privacy")

      expect(privacy_page).to be_loaded
      expect(privacy_page.main_text).to include("boardgames_voting.session", "within 30 days")
    end
  end
end
