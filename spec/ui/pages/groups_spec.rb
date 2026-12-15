# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/groups_page"

RSpec.describe "Page: /groups" do
  include SeleniumServer
  include UiLoginHelper

  include_context "with sample voting app"

  it "lists the user's groups and pending incoming invitation count" do
    bob = app.authenticator.register(email: "bob@example.test", password: default_user_password, display_name: "Bob")
    app.groups_repo.create(name: "Friday Night", creator_id: default_user.id)
    invited_group = app.groups_repo.create(name: "Sunday Crew", creator_id: bob.id)
    app.group_invitations_repo.invite(group_id: invited_group.id, inviter_id: bob.id, invitee_id: default_user.id)

    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      groups_page = UiPages::GroupsPage.new(driver:, base_url:, wait:)
      groups_page.visit

      expect(groups_page).to be_loaded
      expect(groups_page.group_names).to eq(["Friday Night"])
      expect(groups_page.pending_invitations_text).to eq("Pending invitations (1)")
    end
  end
end
