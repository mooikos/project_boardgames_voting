# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/group_invitations_page"

RSpec.describe "Page: /groups/:group_id/invitations" do
  include SeleniumServer
  include UiLoginHelper

  include_context "with sample voting app"

  it "searches players by display name, sends an invitation, and cancels it" do
    app.authenticator.register(email: "bob@example.test", password: default_user_password, display_name: "Bob")
    group = app.groups_repo.create(name: "Friday Night", creator_id: default_user.id)

    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      invitations_page = UiPages::GroupInvitationsPage.new(driver:, base_url:, wait:)
      invitations_page.visit_group(group.id)
      expect(invitations_page).to be_loaded

      invitations_page.search("bob")
      expect(invitations_page.candidate_names).to eq(["Bob"])

      invitations_page.invite("Bob")
      expect(invitations_page.pending_entries.join(" ")).to include("Bob")

      invitations_page.cancel_invitation("Bob")
      expect(invitations_page.pending_entries).to be_empty
    end
  end
end
