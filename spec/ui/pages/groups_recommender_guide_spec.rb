# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/group_recommender_guide_page"

RSpec.describe "Page: /groups/:group_id/recommender/guide" do
  include SeleniumServer
  include UiLoginHelper

  include_context "with sample voting app"

  let(:group) { app.groups_repo.create(name: "Friday Night", creator_id: default_user.id) }

  it "lets members interactively experiment with the 4-player, 6-game sandbox" do
    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      guide_page = UiPages::GroupRecommenderGuidePage.new(driver:, base_url:, wait:)
      guide_page.visit_group(group.id)
      expect(guide_page).to be_loaded
      expect(guide_page.summary_text).to include("min_comparisons): 2")
      expect(guide_page.ranking_entries.first).to include("Harbor Traders", "score: 5.77")

      guide_page.toggle_participant("Dave").enter_play_recency_weight("0").submit_sandbox

      expect(guide_page.current_url).to include("play_recency_weight=0#sandbox")
      expect([guide_page.summary_text, guide_page.ranking_entries.first]).to contain_exactly(
        include("min_comparisons): 4"),
        include("Meadows & Mills")
      )
    end
  end
end
