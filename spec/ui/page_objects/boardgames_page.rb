# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class BoardgamesPage < BasePage
    PATH = "/boardgames"
    HEADING = "Boardgames"

    # Elements

    def add_boardgame_link
      wait.until { driver.find_element(css: 'main a[href="/boardgames/new"]') }
    end

    def boardgame_rows
      wait.until { non_empty_elements("main ul.item-list li") }
    end

    def bgg_link_elements
      wait.until { non_empty_elements('main ul.item-list li a[href*="boardgamegeek.com"]') }
    end

    # Queries

    def entries
      boardgame_rows.map(&:text)
    end

    def bgg_links
      bgg_link_elements.map { |link| link.attribute("href") }
    end

    private

    def non_empty_elements(css_selector)
      elements = driver.find_elements(css: css_selector)
      return nil if elements.empty?

      elements
    end
  end
end
