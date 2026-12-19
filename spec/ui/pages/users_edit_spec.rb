# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/users_edit_page"
require_relative "../page_objects/votes_new_page"

RSpec.describe "Page: /users/me/edit" do
  include SeleniumServer
  include UiLoginHelper

  include_context "with sample voting app"

  it "lets the signed-in user update their display name from Account settings" do
    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      votes_page = UiPages::VotesNewPage.new(driver:, base_url:, wait:)
      votes_page.click_account_link("Account settings")

      edit_page = UiPages::UsersEditPage.new(driver:, base_url:, wait:)
      expect(edit_page).to be_loaded
      expect(edit_page.email_input.attribute("disabled")).to eq("true")

      edit_page.update_display_name("Tabletop Alex")

      expect(edit_page.notice_text).to eq("Display name updated.")
      expect(edit_page.nav_text).to include("Tabletop Alex")
    end
  end
end
