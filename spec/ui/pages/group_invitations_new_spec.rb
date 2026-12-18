# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/group_invitations_new_page"
require_relative "../page_objects/group_invitations_page"

RSpec.describe "Page: /groups/:group_id/invitations/new" do
  include SeleniumServer
  include UiLoginHelper

  include_context "with sample voting app"

  it "searches players by display name and sends an invitation" do
    app.authenticator.register(email: "bob@example.test", password: default_user_password, display_name: "Bob")
    group = app.groups_repo.create(name: "Friday Night", creator_id: default_user.id)

    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      new_page = UiPages::GroupInvitationsNewPage.new(driver:, base_url:, wait:)
      new_page.visit_group(group.id)
      expect(new_page).to be_loaded

      new_page.search("bob")
      expect(new_page.candidate_names).to eq(["Bob"])

      new_page.invite("Bob")
      invitations_page = UiPages::GroupInvitationsPage.new(driver:, base_url:, wait:)
      expect(invitations_page).to be_loaded
      expect(invitations_page.pending_entries.join(" ")).to include("Bob")
    end
  end
end
