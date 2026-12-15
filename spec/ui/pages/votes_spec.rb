# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/votes_index_page"

RSpec.describe "Page: /votes" do
  include SeleniumServer
  include UiLoginHelper

  include_context "with sample voting app"

  def visit_votes_page(driver:, base_url:, wait:)
    log_in_default_user(driver:, base_url:, wait:)
    votes_page = UiPages::VotesIndexPage.new(driver:, base_url:, wait:)
    votes_page.visit
    expect(votes_page).to be_loaded
    votes_page
  end

  it "filters recorded comparisons by boardgame" do
    brass = boardgames_repo.create(bgg_id: 224_517, name: "Brass: Birmingham")
    record_vote(wingspan, azul, outcome: :left)
    record_vote(azul, brass, outcome: :right)

    with_browser(app) do |driver, base_url, wait|
      votes_page = visit_votes_page(driver:, base_url:, wait:)
      votes_page.filter_by_boardgame(brass.name)
      wait.until { votes_page.entries.size == 1 }

      expect(votes_page.entries.first).to include("Preferred #{brass.name} over #{azul.name}")
    end
  end

  it "deletes a comparison directly from /votes after confirmation" do
    record_vote(wingspan, azul, outcome: :left)

    with_browser(app) do |driver, base_url, wait|
      votes_page = visit_votes_page(driver:, base_url:, wait:)
      votes_page.click_delete("Preferred #{wingspan.name} over #{azul.name}", accept: false)
      expect(votes_page.entries.size).to eq(1)

      votes_page.click_delete("Preferred #{wingspan.name} over #{azul.name}", accept: true)
      wait.until { votes_page.entries.empty? }
      expect(votes_page.entries).to be_empty
    end
  end
end
