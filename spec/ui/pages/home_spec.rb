# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/home_page"
require_relative "../page_objects/sessions_new_page"
require_relative "../page_objects/votes_new_page"

RSpec.describe "Page: /" do
  include SeleniumServer
  include UiLoginHelper

  include_context "with sample voting app"

  it "shows the comparison mockup to signed-out visitors and sends mockup clicks to /sessions/new" do
    with_browser(app) do |driver, base_url, wait|
      home_page = UiPages::HomePage.new(driver:, base_url:, wait:)
      home_page.visit
      expect(home_page).to be_loaded
      expect(home_page.mockup_game_names).to eq(["Meadows & Mills", "Harbor Traders"])

      home_page.click_mockup_game("Meadows & Mills")
      expect(UiPages::SessionsNewPage.new(driver:, base_url:, wait:)).to be_loaded
    end
  end

  it "redirects signed-in users directly to /votes/new" do
    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      UiPages::HomePage.new(driver:, base_url:, wait:).visit

      expect(UiPages::VotesNewPage.new(driver:, base_url:, wait:)).to be_loaded
    end
  end
end
