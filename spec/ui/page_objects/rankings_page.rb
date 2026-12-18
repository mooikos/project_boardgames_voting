# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class RankingsPage < BasePage
    PATH = "/rankings"
    HEADING = "Your Rankings"

    def entries
      wait.until { driver.find_elements(css: "ol li") }.map(&:text)
    end

    def unplayed_entries
      driver.find_elements(css: "#unplayed-games ul.item-list li").map(&:text)
    end

    def notice_text
      wait.until { driver.find_element(css: 'main [role="status"]') }.text.strip
    end

    def mark_now_played(game_name)
      item = wait.until { find_unplayed_item(game_name) }
      item.find_element(css: 'button[type="submit"]').click
      self
    end

    private

    def find_unplayed_item(game_name)
      driver.find_elements(css: "#unplayed-games ul.item-list li").find { |item| item.text.include?(game_name) }
    end
  end
end
