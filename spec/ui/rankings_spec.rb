# frozen_string_literal: true

require_relative "../support/selenium_server"
require_relative "pages/rankings_page"
require_relative "pages/sessions_new_page"
require_relative "pages/votes_new_page"

RSpec.describe "Rankings UI" do
  include SeleniumServer

  include_context "with sample voting app"

  before { record_vote(wingspan, azul, outcome: :left) }

  it "displays ranked games with score and comparison count" do
    with_browser(app) do |driver, base_url, wait|
      sessions_new_page = UiPages::SessionsNewPage.new(driver:, base_url:, wait:)
      sessions_new_page.visit
      sessions_new_page.log_in(email: default_user.email, password: default_user_password)
      UiPages::VotesNewPage.new(driver:, base_url:, wait:).loaded?

      rankings_page = UiPages::RankingsPage.new(driver:, base_url:, wait:)
      rankings_page.visit
      expect(rankings_page).to be_loaded
      entries = rankings_page.entries

      expect(entries.first).to include(wingspan.name, "score: 1", "1 comparison(s)")
      expect(entries.last).to include(azul.name, "score: -1", "1 comparison(s)")
    end
  end
end
