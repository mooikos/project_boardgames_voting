# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/group_invitations_new_page"
require_relative "../page_objects/group_invitations_page"
require_relative "../page_objects/group_recommender_page"
require_relative "../page_objects/group_show_page"
require_relative "../page_objects/groups_new_page"
require_relative "../page_objects/groups_page"
require_relative "../page_objects/sessions_new_page"
require_relative "../page_objects/users_group_invitations_page"
require_relative "../page_objects/votes_new_page"

RSpec.describe "Flow: Group invitation and combined rankings" do
  include SeleniumServer
  include UiLoginHelper

  include_context "with sample voting app"

  let(:bob) do
    app.authenticator.register(email: "bob@example.test", password: default_user_password, display_name: "Bob")
  end

  before do
    record_vote(wingspan, azul, outcome: :left)
    record_vote(wingspan, azul, outcome: :left, voter: bob)
    app.users_owned_repo.mark(user_id: default_user.id, boardgame_id: wingspan.id)
  end

  def create_group_as_default_user(driver:, base_url:, wait:)
    log_in_default_user(driver:, base_url:, wait:)
    groups_page = UiPages::GroupsPage.new(driver:, base_url:, wait:)
    groups_page.click_nav("Groups")
    expect(groups_page).to be_loaded

    groups_page.click_new_group
    UiPages::GroupsNewPage.new(driver:, base_url:, wait:).create_group(name: "Friday Night")
  end

  def invite_bob_and_log_out(driver:, base_url:, wait:)
    invitations_page = open_group_invitations_page(driver:, base_url:, wait:)
    invitations_page.click_invite_players
    send_invitation_to_bob(driver:, base_url:, wait:)
    expect(invitations_page).to be_loaded
    invitations_page.click_log_out
  end

  def open_group_invitations_page(driver:, base_url:, wait:)
    show_page = UiPages::GroupShowPage.new(driver:, base_url:, wait:)
    expect(show_page).to be_loaded
    show_page.click_invite_players
    invitations_page = UiPages::GroupInvitationsPage.new(driver:, base_url:, wait:)
    expect(invitations_page).to be_loaded
    invitations_page
  end

  def send_invitation_to_bob(driver:, base_url:, wait:)
    new_invite_page = UiPages::GroupInvitationsNewPage.new(driver:, base_url:, wait:)
    expect(new_invite_page).to be_loaded
    new_invite_page.search("bob")
    new_invite_page.invite("Bob")
  end

  def sign_in_as_bob(driver:, base_url:, wait:)
    sessions_page = UiPages::SessionsNewPage.new(driver:, base_url:, wait:)
    expect(sessions_page).to be_loaded
    sessions_page.log_in(email: bob.email, password: default_user_password)
    expect(UiPages::VotesNewPage.new(driver:, base_url:, wait:)).to be_loaded
  end

  def accept_invitation_as_bob(driver:, base_url:, wait:)
    groups_page = UiPages::GroupsPage.new(driver:, base_url:, wait:)
    groups_page.click_nav("Groups")
    expect(groups_page).to be_loaded
    groups_page.click_pending_invitations

    inbox_page = UiPages::UsersGroupInvitationsPage.new(driver:, base_url:, wait:)
    expect(inbox_page).to be_loaded
    inbox_page.accept("Friday Night")
  end

  def verify_game_recommender_and_return(show_page:, driver:, base_url:, wait:)
    show_page.click_game_recommender
    recommender_page = UiPages::GroupRecommenderPage.new(driver:, base_url:, wait:)
    expect(recommender_page).to be_loaded
    expect(recommender_page.ranking_entries.first).to include(wingspan.name, "2 of 2 participants compared", "score: 2")
    recommender_page.click_group_details
  end

  it "lets one player create a group and invite another, who accepts, sees recommendations, and leaves" do
    with_browser(app) do |driver, base_url, wait|
      create_group_as_default_user(driver:, base_url:, wait:)
      invite_bob_and_log_out(driver:, base_url:, wait:)
      sign_in_as_bob(driver:, base_url:, wait:)
      accept_invitation_as_bob(driver:, base_url:, wait:)

      show_page = UiPages::GroupShowPage.new(driver:, base_url:, wait:)
      expect(show_page).to be_loaded
      verify_game_recommender_and_return(show_page:, driver:, base_url:, wait:)
      expect(show_page).to be_loaded
      show_page.leave_group

      groups_page = UiPages::GroupsPage.new(driver:, base_url:, wait:)
      expect(groups_page).to be_loaded
      expect(groups_page.group_names).to be_empty
    end
  end
end
