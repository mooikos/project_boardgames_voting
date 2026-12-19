# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/group_plays_new_page"
require_relative "../page_objects/group_plays_page"
require_relative "../page_objects/group_recommender_page"

RSpec.describe "Page: /groups/:group_id/plays" do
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
    app.users_owned_repo.mark(user_id: default_user.id, boardgame_id: wingspan.id)
    app.users_owned_repo.mark(user_id: bob.id, boardgame_id: azul.id)
  end

  def open_new_play_from_recommender(driver:, base_url:, wait:)
    recommender_page = UiPages::GroupRecommenderPage.new(driver:, base_url:, wait:)
    recommender_page.visit_group(group.id)
    recommender_page.click_log_play(azul.name)
    recommender_page
  end

  it "logs a play from the recommender and cools down its recommendation" do
    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      recommender_page = open_new_play_from_recommender(driver:, base_url:, wait:)

      new_play_page = UiPages::GroupPlaysNewPage.new(driver:, base_url:, wait:)
      expect(new_play_page).to be_loaded
      expect(new_play_page.selected_boardgame_name).to eq(azul.name)
      new_play_page.log_play(notes: "Great game night!")

      plays_page = UiPages::GroupPlaysPage.new(driver:, base_url:, wait:)
      expect(plays_page.notice_text).to eq("Logged play for Azul.")
      expect(plays_page.play_entries.first).to include("Azul", "Great game night!")

      plays_page.click_recommender
      expect(recommender_page.ranking_entries.last).to include(azul.name, "Last played today", "score: 0.5")
    end
  end

  it "deletes a logged play from play history after confirmation" do
    app.group_plays_repo.record(
      BoardgamesVoting::GroupPlays::NewPlay.new(
        group_id: group.id, boardgame_id: azul.id, played_on: Date.today,
        participant_ids: [default_user.id, bob.id], recorded_by_user_id: default_user.id
      )
    )

    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      plays_page = UiPages::GroupPlaysPage.new(driver:, base_url:, wait:)
      plays_page.visit_group(group.id)
      expect(plays_page).to be_loaded

      plays_page.delete_play(azul.name)
      expect(plays_page.play_entries).to be_empty
    end
  end
end
