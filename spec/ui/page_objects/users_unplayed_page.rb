# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class UsersUnplayedPage < BasePage
    PATH = "/users/me/unplayed"
    HEADING = "Unplayed Games"

    # Elements

    def unplayed_rows
      driver.find_elements(css: "main ul.item-list li")
    end

    def include_again_button(game_name)
      item = wait.until { unplayed_rows.find { |row| row.text.include?(game_name) } }
      item.find_element(css: 'button[type="submit"]')
    end

    def notice_banner
      wait.until { driver.find_element(css: 'main [role="status"]') }
    end

    # Actions

    def click_include_again(game_name)
      button = include_again_button(game_name)
      button.click
      wait_for_reload(button)
    end

    # Queries

    def unplayed_entries
      unplayed_rows.map(&:text)
    end

    def notice_text
      notice_banner.text.strip
    end
  end
end
