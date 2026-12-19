# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/group_show_page"

RSpec.describe "Page: /groups/:id" do
  include SeleniumServer
  include UiLoginHelper

  include_context "with sample voting app"

  let(:bob) do
    app.authenticator.register(email: "bob@example.test", password: default_user_password, display_name: "Bob")
  end
  let(:group) { app.groups_repo.create(name: "Friday Night", creator_id: default_user.id) }

  before do
    app.groups_repo.add_member(group_id: group.id, user_id: bob.id)
  end

  it "lists group members and lets a member remove another member" do
    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      show_page = UiPages::GroupShowPage.new(driver:, base_url:, wait:)
      show_page.visit_group(group.id)

      expect(show_page).to be_loaded
      expect(show_page.group_name).to eq("Friday Night")
      expect(show_page.member_entries.join(" ")).to include("Bob")

      show_page.remove_member("Bob")

      expect(show_page).to be_loaded
      expect(show_page.member_entries.join(" ")).not_to include("Bob")
    end
  end

  it "wraps header action buttons cleanly on mobile without horizontal overflow" do
    with_browser(app) do |driver, base_url, wait|
      driver.manage.window.resize_to(390, 844)
      log_in_default_user(driver:, base_url:, wait:)
      show_page = UiPages::GroupShowPage.new(driver:, base_url:, wait:)
      show_page.visit_group(group.id)
      expect(show_page).to be_loaded

      overflow = driver.execute_script("return document.documentElement.scrollWidth > window.innerWidth;")
      expect(overflow).to be(false)
    end
  end
end
