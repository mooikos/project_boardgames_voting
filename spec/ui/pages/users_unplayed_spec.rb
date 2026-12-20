# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/users_unplayed_page"
require_relative "../page_objects/votes_new_page"

RSpec.describe "Page: /users/me/unplayed" do
  include SeleniumServer
  include UiLoginHelper

  include_context "with sample voting app"

  it "lists unplayed games from the account menu and restores a game via Include again" do
    brass = boardgames_repo.create(bgg_id: 224_517, name: "Brass: Birmingham")
    app.users_unplayed_repo.mark(user_id: default_user.id, boardgame_id: brass.id)

    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      UiPages::VotesNewPage.new(driver:, base_url:, wait:).click_account_link("Unplayed games")

      unplayed_page = UiPages::UsersUnplayedPage.new(driver:, base_url:, wait:)
      expect(unplayed_page).to be_loaded
      expect(unplayed_page.unplayed_entries.join(" ")).to include(brass.name, "Include again")

      unplayed_page.click_include_again(brass.name)

      expect(unplayed_page.notice_text).to eq("#{brass.name} is available for comparisons again.")
      expect(unplayed_page.unplayed_entries).to be_empty
    end
  end
end
