# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/votes_new_page"

RSpec.describe "Page: /votes/new" do
  include SeleniumServer
  include UiLoginHelper

  include_context "with sample voting app"

  it "records the preference and shows completion when clicking the last pair" do
    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      votes_page = UiPages::VotesNewPage.new(driver:, base_url:, wait:)
      votes_page.choose(wingspan.name)

      expect(votes_page).to be_completed
      expect(votes_page.current_url).to end_with(UiPages::VotesNewPage::PATH)
    end
  end

  it "skips a pair and shows completion when skipping the last pair" do
    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      votes_page = UiPages::VotesNewPage.new(driver:, base_url:, wait:)
      votes_page.skip_pair

      expect(votes_page).to be_completed
    end
  end

  it "prompts before marking a game as not played and hides it once confirmed" do
    boardgames_repo.create(bgg_id: 224_517, name: "Brass: Birmingham")

    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      votes_page = UiPages::VotesNewPage.new(driver:, base_url:, wait:)
      target_game = votes_page.displayed_game_names.first

      votes_page.mark_unplayed(target_game, accept: false)
      expect(votes_page.displayed_game_names).to include(target_game)

      votes_page.mark_unplayed(target_game, accept: true)
      wait.until { !votes_page.displayed_game_names.include?(target_game) }
      expect(votes_page.displayed_game_names).not_to include(target_game)
    end
  end
end
