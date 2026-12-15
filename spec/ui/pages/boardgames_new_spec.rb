# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/boardgames_new_page"

RSpec.describe "Page: /boardgames/new" do
  include SeleniumServer
  include UiLoginHelper

  include_context "with sample voting app"

  let(:classic_hit) { BoardgamesVoting::Bgg::SearchHit.new(bgg_id: 13, name: "Catan", year_published: 1995) }
  let(:terra_hit) { BoardgamesVoting::Bgg::SearchHit.new(bgg_id: 120_677, name: "Terra Mystica", year_published: 2012) }

  it "applies the default min_year=2000 and exclude_expansions filters" do
    expect(bgg_client).to receive(:search)
      .with(query: "Game", exclude_expansions: true)
      .and_return([classic_hit, terra_hit])

    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      new_page = UiPages::BoardgamesNewPage.new(driver:, base_url:, wait:)
      new_page.visit
      expect(new_page).to be_loaded

      expect(new_page.min_year_value).to eq("2000")
      expect(new_page.exclude_expansions_checked?).to be(true)
      new_page.search("Game")
      expect(new_page.results).to eq(["Terra Mystica (2012)\nView on BGG\nAdd"])
    end
  end

  it "respects custom release year bounds and the exclude_expansions toggle" do
    expect(bgg_client).to receive(:search)
      .with(query: "Game", exclude_expansions: false)
      .and_return([classic_hit, terra_hit])

    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      new_page = UiPages::BoardgamesNewPage.new(driver:, base_url:, wait:)
      new_page.visit
      new_page.apply_filters(min_year: "", max_year: "2010", exclude_expansions: false)
      new_page.search("Game")

      expect(new_page.results).to eq(["Catan (1995)\nView on BGG\nAdd"])
    end
  end
end
