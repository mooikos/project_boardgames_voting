# frozen_string_literal: true

require_relative "../support/selenium_server"
require_relative "pages/rankings_page"

RSpec.describe "Rankings UI" do
  include SeleniumServer

  include_context "with sample voting app"

  let(:votes) { [build_vote(wingspan, azul, outcome: :left)] }

  it "displays ranked games with score and comparison count" do
    with_browser(app) do |driver, base_url, wait|
      rankings_page = UiPages::RankingsPage.new(driver:, base_url:, wait:)
      rankings_page.visit
      entries = rankings_page.entries

      expect(entries.first).to include(wingspan[:name], "score: 1", "1 comparison(s)")
      expect(entries.last).to include(azul[:name], "score: -1", "1 comparison(s)")
    end
  end
end
