# frozen_string_literal: true

require_relative "../support/selenium_server"
require_relative "page_objects/rankings_page"
require_relative "page_objects/sessions_new_page"
require_relative "page_objects/votes_new_page"

RSpec.describe "Rankings UI" do
  include SeleniumServer

  include_context "with sample voting app"

  before { record_vote(wingspan, azul, outcome: :left) }

  def log_in_and_visit_rankings(driver:, base_url:, wait:)
    sessions_new_page = UiPages::SessionsNewPage.new(driver:, base_url:, wait:)
    sessions_new_page.visit
    sessions_new_page.log_in(email: default_user.email, password: default_user_password)
    UiPages::VotesNewPage.new(driver:, base_url:, wait:).loaded?

    rankings_page = UiPages::RankingsPage.new(driver:, base_url:, wait:)
    rankings_page.visit
    expect(rankings_page).to be_loaded
    rankings_page
  end

  it "displays ranked games with score and comparison count" do
    with_browser(app) do |driver, base_url, wait|
      rankings_page = log_in_and_visit_rankings(driver:, base_url:, wait:)
      entries = rankings_page.entries

      expect(entries.first).to include(wingspan.name, "score: 1", "1 comparison(s)")
      expect(entries.last).to include(azul.name, "score: -1", "1 comparison(s)")
    end
  end

  it "lists unplayed games separately and shows confirmation feedback when restored via Now played" do
    brass = boardgames_repo.create(bgg_id: 224_517, name: "Brass: Birmingham")
    app.users_unplayed_repo.mark(user_id: default_user.id, boardgame_id: brass.id)

    with_browser(app) do |driver, base_url, wait|
      rankings_page = log_in_and_visit_rankings(driver:, base_url:, wait:)

      expect(rankings_page.entries.join(" ")).not_to include(brass.name)
      expect(rankings_page.unplayed_entries.join(" ")).to include(brass.name, "Now played")

      rankings_page.mark_now_played(brass.name)

      expect(rankings_page.notice_text).to eq("#{brass.name} is available for comparisons again.")
      expect(rankings_page.unplayed_entries).to be_empty
    end
  end
end
