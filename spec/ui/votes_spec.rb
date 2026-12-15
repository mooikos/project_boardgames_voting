# frozen_string_literal: true

require_relative "../support/selenium_server"
require_relative "page_objects/sessions_new_page"
require_relative "page_objects/votes_index_page"
require_relative "page_objects/votes_new_page"

RSpec.describe "Votes UI" do
  include SeleniumServer

  include_context "with sample voting app"

  def log_in_default_user(driver:, base_url:, wait:)
    sessions_new_page = UiPages::SessionsNewPage.new(driver:, base_url:, wait:)
    sessions_new_page.visit
    sessions_new_page.log_in(email: default_user.email, password: default_user_password)
    expect(UiPages::VotesNewPage.new(driver:, base_url:, wait:)).to be_loaded
  end

  def visit_history_page(driver:, base_url:, wait:)
    log_in_default_user(driver:, base_url:, wait:)
    history_page = UiPages::VotesIndexPage.new(driver:, base_url:, wait:)
    history_page.visit
    expect(history_page).to be_loaded
    history_page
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

  it "filters comparisons by boardgame and updates an outcome from /votes/:id/edit" do
    brass = boardgames_repo.create(bgg_id: 224_517, name: "Brass: Birmingham")
    record_vote(wingspan, azul, outcome: :left)
    record_vote(azul, brass, outcome: :left)

    with_browser(app) do |driver, base_url, wait|
      history_page = visit_history_page(driver:, base_url:, wait:)
      history_page.filter_by_boardgame(brass.name)
      wait.until { history_page.entries.size == 1 }

      edit_page = history_page.click_edit("Preferred #{azul.name} over #{brass.name}")
      expect(edit_page).to be_loaded
      edit_page.update_outcome("right")
      expect(history_page).to be_loaded
      expect(history_page.entries.join(" | ")).to include("Preferred #{brass.name} over #{azul.name}")
    end
  end

  it "confirms before deleting a comparison from /votes/:id/edit" do
    record_vote(wingspan, azul, outcome: :left)

    with_browser(app) do |driver, base_url, wait|
      history_page = visit_history_page(driver:, base_url:, wait:)
      edit_page = history_page.click_edit("Preferred #{wingspan.name} over #{azul.name}")
      expect(edit_page).to be_loaded

      edit_page.delete(accept: false)
      expect(edit_page).to be_loaded

      edit_page.delete(accept: true)
      expect(history_page).to be_loaded
      expect(history_page.entries).to be_empty
    end
  end

  it "deletes a comparison directly from /votes after confirmation" do
    record_vote(wingspan, azul, outcome: :left)

    with_browser(app) do |driver, base_url, wait|
      history_page = visit_history_page(driver:, base_url:, wait:)
      history_page.click_delete("Preferred #{wingspan.name} over #{azul.name}", accept: false)
      expect(history_page.entries.size).to eq(1)

      history_page.click_delete("Preferred #{wingspan.name} over #{azul.name}", accept: true)
      wait.until { history_page.entries.empty? }
      expect(history_page.entries).to be_empty
    end
  end
end
