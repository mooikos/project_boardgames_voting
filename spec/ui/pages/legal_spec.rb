# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../page_objects/legal_page"

RSpec.describe "Page: /legal" do
  include SeleniumServer

  include_context "with sample voting app"

  it "is reachable from the global footer while signed out" do
    with_browser(app) do |driver, base_url, wait|
      driver.navigate.to("#{base_url}/")
      legal_page = UiPages::LegalPage.new(driver:, base_url:, wait:)

      legal_page.click_footer_link("Legal notice")

      expect(legal_page).to be_loaded
      expect(legal_page.main_text).to include("Provider information", "BoardGameGeek")
    end
  end
end
