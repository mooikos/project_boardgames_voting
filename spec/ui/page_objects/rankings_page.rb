# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class RankingsPage < BasePage
    PATH = "/rankings"
    HEADING = "Your Rankings"

    # Elements

    def ranked_rows
      wait.until { driver.find_elements(css: "main ol.item-list li") }
    end

    def unplayed_games_link
      wait.until { driver.find_element(css: 'main a[href="/users/me/unplayed"]') }
    end

    # Actions

    def click_unplayed_games
      unplayed_games_link.click
    end

    # Queries

    def entries
      ranked_rows.map(&:text)
    end
  end
end
