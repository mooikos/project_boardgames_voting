# frozen_string_literal: true

require_relative "../support/selenium_server"
require_relative "pages/vote_page"

RSpec.describe "Vote UI" do
  include SeleniumServer

  include_context "with sample voting app"

  it "records the preference and shows completion when clicking the last pair" do
    with_browser(app) do |driver, base_url, wait|
      vote_page = UiPages::VotePage.new(driver:, base_url:, wait:)
      vote_page.visit
      vote_page.choose(wingspan[:name])

      expect(vote_page).to be_completed
      expect(vote_page.current_url).to end_with(UiPages::VotePage::PATH)
    end
  end

  it "navigates to /rankings when clicking My Rankings" do
    with_browser(app) do |driver, base_url, wait|
      vote_page = UiPages::VotePage.new(driver:, base_url:, wait:)
      vote_page.visit
      rankings_page = vote_page.go_to_rankings

      expect(rankings_page.current_url).to end_with(UiPages::RankingsPage::PATH)
    end
  end
end
