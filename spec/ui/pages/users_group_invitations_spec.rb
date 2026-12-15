# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/users_group_invitations_page"

RSpec.describe "Page: /users/me/group_invitations" do
  include SeleniumServer
  include UiLoginHelper

  include_context "with sample voting app"

  it "shows the async refresh hint and lets the user decline an invitation" do
    bob = app.authenticator.register(email: "bob@example.test", password: default_user_password, display_name: "Bob")
    group = app.groups_repo.create(name: "Friday Night", creator_id: bob.id)
    app.group_invitations_repo.invite(group_id: group.id, inviter_id: bob.id, invitee_id: default_user.id)

    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      inbox_page = UiPages::UsersGroupInvitationsPage.new(driver:, base_url:, wait:)
      inbox_page.visit

      expect(inbox_page).to be_loaded
      expect(inbox_page.subtitle_text).to include("Refresh this page")
      expect(inbox_page.invitation_entries.first).to include("Friday Night", "Invited by Bob")

      inbox_page.decline("Friday Night")

      expect(inbox_page).to be_loaded
      expect(inbox_page.invitation_entries).to be_empty
    end
  end
end
