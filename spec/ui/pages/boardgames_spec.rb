# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/boardgames_page"

RSpec.describe "Page: /boardgames" do
  include SeleniumServer
  include UiLoginHelper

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

  it "lets signed-in players toggle ownership and filter by Show only owned by me" do
    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      boardgames_page = UiPages::BoardgamesPage.new(driver:, base_url:, wait:)
      boardgames_page.visit
      expect(boardgames_page).to be_loaded

      boardgames_page.toggle_owned(wingspan.name)
      expect(boardgames_page.owned?(wingspan.name)).to be(true)

      boardgames_page.toggle_owned_only
      expect(boardgames_page.entries.join(" ")).to include(wingspan.name)
      expect(boardgames_page.entries.join(" ")).not_to include(azul.name)

      boardgames_page.toggle_owned_only
      expect(boardgames_page.entries.join(" ")).to include(wingspan.name, azul.name)
    end
  end
end
