# frozen_string_literal: true

require_relative "../support/selenium_server"
require_relative "pages/sessions_new_page"
require_relative "pages/votes_new_page"

RSpec.describe "Votes UI" do
  include SeleniumServer

  include_context "with sample voting app"

  def log_in_default_user(driver:, base_url:, wait:)
    sessions_new_page = UiPages::SessionsNewPage.new(driver:, base_url:, wait:)
    sessions_new_page.visit
    sessions_new_page.log_in(email: default_user.email, password: default_user_password)
  end

  it "records the preference and shows completion when clicking the last pair" do
    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      votes_page = UiPages::VotesNewPage.new(driver:, base_url:, wait:)
      expect(votes_page).to be_loaded
      votes_page.choose(wingspan.name)

      expect(votes_page).to be_completed
      expect(votes_page.current_url).to end_with(UiPages::VotesNewPage::PATH)
    end
  end

  it "navigates to /rankings when clicking My Rankings" do
    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      votes_page = UiPages::VotesNewPage.new(driver:, base_url:, wait:)
      expect(votes_page).to be_loaded
      rankings_page = votes_page.go_to_rankings

      expect(rankings_page).to be_loaded
    end
  end

  it "skips a pair and shows completion when skipping the last pair" do
    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      votes_page = UiPages::VotesNewPage.new(driver:, base_url:, wait:)
      expect(votes_page).to be_loaded
      votes_page.skip_pair

      expect(votes_page).to be_completed
    end
  end

  it "prompts before marking a game as not played and hides it once confirmed" do
    boardgames_repo.create(bgg_id: 224_517, name: "Brass: Birmingham")

    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      votes_page = UiPages::VotesNewPage.new(driver:, base_url:, wait:)
      expect(votes_page).to be_loaded
      target_game = votes_page.displayed_game_names.first

      votes_page.mark_unplayed(target_game, accept: false)
      expect(votes_page.displayed_game_names).to include(target_game)

      votes_page.mark_unplayed(target_game, accept: true)
      wait.until { !votes_page.displayed_game_names.include?(target_game) }
      expect(votes_page.displayed_game_names).not_to include(target_game)
    end
  end
end
