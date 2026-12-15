# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../page_objects/boardgames_page"

RSpec.describe "Page: /boardgames" do
  include SeleniumServer

  include_context "with sample voting app"

  it "displays saved boardgames with their BoardGameGeek links" do
    with_browser(app) do |driver, base_url, wait|
      boardgames_page = UiPages::BoardgamesPage.new(driver:, base_url:, wait:)
      boardgames_page.visit
      expect(boardgames_page).to be_loaded

      entries = boardgames_page.entries
      links = boardgames_page.bgg_links

      expect(entries.join(" ")).to include(wingspan.name, azul.name)
      expect(links).to include(wingspan.bgg_url, azul.bgg_url)
    end
  end
end
