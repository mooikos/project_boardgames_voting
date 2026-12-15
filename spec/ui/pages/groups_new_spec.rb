# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/group_show_page"
require_relative "../page_objects/groups_new_page"

RSpec.describe "Page: /groups/new" do
  include SeleniumServer
  include UiLoginHelper

  include_context "with sample voting app"

  it "creates a new group and redirects to its rankings page" do
    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      new_page = UiPages::GroupsNewPage.new(driver:, base_url:, wait:)
      new_page.visit
      expect(new_page).to be_loaded

      new_page.create_group(name: "Friday Night")

      show_page = UiPages::GroupShowPage.new(driver:, base_url:, wait:)
      expect(show_page).to be_loaded
      expect(show_page.group_name).to eq("Friday Night")
      expect(show_page.member_entries.first).to include(default_user.display_name, "(you)")
    end
  end
end
