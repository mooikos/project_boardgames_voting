# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/boardgames_new_page"
require_relative "../page_objects/boardgames_page"

RSpec.describe "Flow: BGG Import" do
  include SeleniumServer
  include UiLoginHelper

  include_context "with sample voting app"

  let(:terra_hit) { BoardgamesVoting::Bgg::SearchHit.new(bgg_id: 120_677, name: "Terra Mystica", year_published: 2012) }
  let(:wingspan_hit) do
    BoardgamesVoting::Bgg::SearchHit.new(bgg_id: wingspan.bgg_id, name: wingspan.name, year_published: 2019)
  end
  let(:terra_details) do
    BoardgamesVoting::Bgg::GameDetails.new(
      bgg_id: terra_hit.bgg_id,
      name: terra_hit.name,
      thumbnail_url: nil,
      image_url: nil
    )
  end

  it "searches BGG on /boardgames/new and saves the chosen game to /boardgames" do
    expect(bgg_client).to receive(:search)
      .with(query: "Terra", exclude_expansions: true)
      .and_return([terra_hit, wingspan_hit])
    expect(bgg_client).to receive(:fetch_game).with(bgg_id: terra_hit.bgg_id).and_return(terra_details)

    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      new_page = UiPages::BoardgamesNewPage.new(driver:, base_url:, wait:)
      new_page.visit
      new_page.search("Terra")
      expect(new_page.results.join(" | ")).to include("Terra Mystica (2012)", "View on BGG", "Already added")

      new_page.click_add("Terra Mystica")
      boardgames_page = UiPages::BoardgamesPage.new(driver:, base_url:, wait:)
      expect(boardgames_page).to be_loaded
      expect(boardgames_page.entries.join(" ")).to include("Terra Mystica")
    end
  end
end
