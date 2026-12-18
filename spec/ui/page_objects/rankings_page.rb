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

    def unplayed_jump_link
      wait.until { driver.find_element(css: 'main a[href="#unplayed-games"]') }
    end

    def unplayed_rows
      driver.find_elements(css: "#unplayed-games ul.item-list li")
    end

    def include_again_button(game_name)
      item = wait.until { find_unplayed_item(game_name) }
      item.find_element(css: 'button[type="submit"]')
    end

    def notice_banner
      wait.until { driver.find_element(css: 'main [role="status"]') }
    end

    # Actions

    def click_include_again(game_name)
      include_again_button(game_name).click
      self
    end

    # Queries

    def entries
      ranked_rows.map(&:text)
    end

    def unplayed_entries
      unplayed_rows.map(&:text)
    end

    def notice_text
      notice_banner.text.strip
    end

    private

    def find_unplayed_item(game_name)
      unplayed_rows.find { |item| item.text.include?(game_name) }
    end
  end
end
