# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/group_invitations_page"

RSpec.describe "Page: /groups/:group_id/invitations" do
  include SeleniumServer
  include UiLoginHelper

  include_context "with sample voting app"

  let(:bob) do
    app.authenticator.register(email: "bob@example.test", password: default_user_password, display_name: "Bob")
  end
  let(:charlie) do
    app.authenticator.register(email: "charlie@example.test", password: default_user_password, display_name: "Charlie")
  end
  let(:group) { app.groups_repo.create(name: "Friday Night", creator_id: default_user.id) }

  before do
    app.group_invitations_repo.invite(group_id: group.id, inviter_id: default_user.id, invitee_id: bob.id)
    app.groups_repo.add_member(group_id: group.id, user_id: charlie.id)
    app.groups_repo.remove_member(group_id: group.id, user_id: charlie.id, actor_id: charlie.id)
  end

  it "lists pending invitations and recent group activity, and cancels a pending invitation" do
    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      invitations_page = UiPages::GroupInvitationsPage.new(driver:, base_url:, wait:)
      invitations_page.visit_group(group.id)
      expect(invitations_page).to be_loaded

      expect(invitations_page.pending_entries.join(" ")).to include("Bob")
      expect(invitations_page.activity_entries.join(" ")).to include("Charlie left the group")

      invitations_page.cancel_invitation("Bob")
      expect(invitations_page.pending_entries).to be_empty
    end
  end
end
