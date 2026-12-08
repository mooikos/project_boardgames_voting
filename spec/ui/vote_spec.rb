# frozen_string_literal: true

require_relative "../support/selenium_server"
require_relative "pages/vote_page"

RSpec.describe "Vote UI" do
  include SeleniumServer

  include_context "with sample voting app"

  it "submits POST /vote and records the preference when clicking a game button" do
    with_browser(app) do |driver, base_url, wait|
      vote_page = UiPages::VotePage.new(driver: driver, base_url: base_url, wait: wait)
      vote_page.visit
      vote_page.choose(wingspan[:name])

      wait.until { votes.size == 1 }
      expect(votes).to eq([{ winner_id: wingspan[:id], loser_id: azul[:id] }])
      expect(vote_page.current_url).to end_with(UiPages::VotePage::PATH)
    end
  end

  it "navigates to /rankings when clicking My Rankings" do
    with_browser(app) do |driver, base_url, wait|
      vote_page = UiPages::VotePage.new(driver: driver, base_url: base_url, wait: wait)
      vote_page.visit
      rankings_page = vote_page.go_to_rankings

      expect(rankings_page.current_url).to end_with(UiPages::RankingsPage::PATH)
    end
  end
end
