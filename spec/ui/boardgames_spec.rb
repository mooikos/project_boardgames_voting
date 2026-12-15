# frozen_string_literal: true

require_relative "../support/selenium_server"
require_relative "page_objects/boardgames_new_page"
require_relative "page_objects/boardgames_page"
require_relative "page_objects/sessions_new_page"
require_relative "page_objects/votes_new_page"

RSpec.describe "Boardgames UI" do
  include SeleniumServer

  include_context "with sample voting app"

  def log_in_default_user(driver:, base_url:, wait:)
    sessions_new_page = UiPages::SessionsNewPage.new(driver:, base_url:, wait:)
    sessions_new_page.visit
    sessions_new_page.log_in(email: default_user.email, password: default_user_password)
    expect(UiPages::VotesNewPage.new(driver:, base_url:, wait:)).to be_loaded
  end

  it "displays saved boardgames with their BoardGameGeek links" do
    with_browser(app) do |driver, base_url, wait|
      boardgames_page = UiPages::BoardgamesPage.new(driver:, base_url:, wait:)
      boardgames_page.visit
      entries = boardgames_page.entries
      links = boardgames_page.bgg_links

      expect(entries.join(" ")).to include(wingspan.name, azul.name)
      expect(links).to include(wingspan.bgg_url, azul.bgg_url)
    end
  end

  describe "searching BGG and adding a boardgame" do
    let(:terra_hit) do
      BoardgamesVoting::Bgg::SearchHit.new(bgg_id: 120_677, name: "Terra Mystica", year_published: 2012)
    end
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

    it "renders live BGG search results and saves the chosen game" do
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

    it "applies the default min_year=2000 and exclude_expansions filters" do
      classic_hit = BoardgamesVoting::Bgg::SearchHit.new(bgg_id: 13, name: "Catan", year_published: 1995)
      expect(bgg_client).to receive(:search)
        .with(query: "Game", exclude_expansions: true)
        .and_return([classic_hit, terra_hit])

      with_browser(app) do |driver, base_url, wait|
        log_in_default_user(driver:, base_url:, wait:)
        new_page = UiPages::BoardgamesNewPage.new(driver:, base_url:, wait:)
        new_page.visit

        expect(new_page.min_year_value).to eq("2000")
        expect(new_page.exclude_expansions_checked?).to be(true)
        new_page.search("Game")
        expect(new_page.results).to eq(["Terra Mystica (2012)\nView on BGG\nAdd"])
      end
    end

    it "respects custom release year bounds and the exclude_expansions toggle" do
      classic_hit = BoardgamesVoting::Bgg::SearchHit.new(bgg_id: 13, name: "Catan", year_published: 1995)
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
end
