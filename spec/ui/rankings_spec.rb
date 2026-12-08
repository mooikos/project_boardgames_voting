# frozen_string_literal: true

require_relative "../support/selenium_server"
require_relative "pages/rankings_page"

RSpec.describe "Rankings UI" do
  include SeleniumServer

  include_context "with sample voting app"

  let(:votes) { [{ winner_id: wingspan[:id], loser_id: azul[:id] }] }

  it "displays ranked games with score and comparison count" do
    with_browser(app) do |driver, base_url, wait|
      rankings_page = UiPages::RankingsPage.new(driver: driver, base_url: base_url, wait: wait)
      rankings_page.visit
      entries = rankings_page.entries

      expect(entries.first).to include(wingspan[:name], "score: 1", "1 comparison(s)")
      expect(entries.last).to include(azul[:name], "score: -1", "1 comparison(s)")
    end
  end
end
