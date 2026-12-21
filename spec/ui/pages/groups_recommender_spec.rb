# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/group_recommender_guide_page"
require_relative "../page_objects/group_recommender_page"

RSpec.describe "Page: /groups/:group_id/recommender" do
  include SeleniumServer
  include UiLoginHelper

  include_context "with sample voting app"

  let(:bob) do
    app.authenticator.register(email: "bob@example.test", password: default_user_password, display_name: "Bob")
  end
  let(:group) { app.groups_repo.create(name: "Friday Night", creator_id: default_user.id) }

  before do
    brass = boardgames_repo.create(bgg_id: 224_517, name: "Brass: Birmingham")
    app.groups_repo.add_member(group_id: group.id, user_id: bob.id)
    record_vote(wingspan, azul, outcome: :left)
    record_vote(wingspan, brass, outcome: :left)
    record_vote(azul, brass, outcome: :left, voter: bob)
    app.users_unplayed_repo.mark(user_id: bob.id, boardgame_id: wingspan.id)
    app.users_owned_repo.mark(user_id: default_user.id, boardgame_id: wingspan.id)
    app.users_owned_repo.mark(user_id: bob.id, boardgame_id: azul.id)
  end

  def visit_recommender_page(driver:, base_url:, wait:)
    log_in_default_user(driver:, base_url:, wait:)
    recommender_page = UiPages::GroupRecommenderPage.new(driver:, base_url:, wait:)
    recommender_page.visit_group(group.id)
    expect(recommender_page).to be_loaded
    recommender_page
  end

  it "filters to owned games by default and re-scores when toggling participants off" do
    with_browser(app) do |driver, base_url, wait|
      recommender_page = visit_recommender_page(driver:, base_url:, wait:)

      expect(recommender_page).to be_owned_reminder_visible
      expect(recommender_page.ranking_entries.first).to include(azul.name, "2 of 2 participants compared", "score: 1")

      recommender_page.toggle_participant("Bob").open_game_filters.toggle_owned_only.submit_filters

      expect(recommender_page).not_to be_owned_reminder_visible
      expect(recommender_page.current_url).to end_with("participant_ids%5B%5D=#{default_user.id}&owned_only=0")
      expect(recommender_page.ranking_entries.first).to include(wingspan.name, "1 of 1 participants compared")
    end
  end

  it "applies custom scoring weights with clean query params and shows scoring help" do
    with_browser(app) do |driver, base_url, wait|
      recommender_page = visit_recommender_page(driver:, base_url:, wait:)

      recommender_page.open_help
      expect(recommender_page.help_panel.text).to include(
        "How group recommendations are scored", "Everyone gets an equal voice"
      )
      expect(recommender_page.help_panel.text).not_to include("min_comparisons", "log10")
      recommender_page.help_toggle.click

      recommender_page.open_scoring_weights.enter_vote_boost_weight("1").enter_unplayed_weight("0.5").submit_filters

      expect(recommender_page.current_url).to end_with("/recommender?vote_boost_weight=1&unplayed_weight=0.5")
      expect(recommender_page.ranking_entries.first).to include(wingspan.name, "score: 1.98")
    end
  end

  it "opens the full scoring guide in a new tab from the ? help popover" do
    with_browser(app) do |driver, base_url, wait|
      recommender_page = visit_recommender_page(driver:, base_url:, wait:)
      guide_page = UiPages::GroupRecommenderGuidePage.new(driver:, base_url:, wait:)

      recommender_page.open_help.click_help_guide_link
      wait.until { driver.window_handles.size == 2 }
      driver.switch_to.window(driver.window_handles.last)
      expect(guide_page).to be_loaded

      guide_page.click_back_to_recommender
      expect(recommender_page).to be_loaded
    end
  end
end
