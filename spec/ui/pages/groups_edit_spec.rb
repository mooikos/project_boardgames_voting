# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/group_edit_page"
require_relative "../page_objects/group_show_page"

RSpec.describe "Page: /groups/:id/edit" do
  include SeleniumServer
  include UiLoginHelper

  include_context "with sample voting app"

  let!(:group) { app.groups_repo.create(name: "Friday Night", creator_id: default_user.id) }

  it "lets a group member rename the group and returns to the group details page" do
    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      show_page = UiPages::GroupShowPage.new(driver:, base_url:, wait:)
      show_page.visit_group(group.id)
      expect(show_page).to be_loaded

      show_page.click_edit_group
      edit_page = UiPages::GroupEditPage.new(driver:, base_url:, wait:)
      expect(edit_page).to be_loaded

      edit_page.rename_group(name: "Saturday Strategy")
      expect(show_page).to be_loaded
      expect(show_page.group_name).to eq("Saturday Strategy")
    end
  end
end
