# frozen_string_literal: true

require_relative "base_page"
require_relative "votes_edit_page"

module UiPages
  class VotesIndexPage < BasePage
    PATH = "/votes"
    HEADING = "My Comparisons"

    # Elements

    def boardgame_filter_select
      wait.until { driver.find_element(id: "boardgame-filter") }
    end

    def comparison_rows
      driver.find_elements(css: "main ul.item-list li")
    end

    # Actions

    def filter_by_boardgame(game_name)
      Selenium::WebDriver::Support::Select.new(boardgame_filter_select).select_by(:text, game_name)
      self
    end

    def click_edit(entry_text)
      item = wait.until { find_entry(entry_text) }
      item.find_element(link_text: "Edit").click
      VotesEditPage.new(driver:, base_url:, wait:)
    end

    def click_delete(entry_text, accept: true)
      item = wait.until { find_entry(entry_text) }
      item.find_element(css: 'button[type="submit"]').click
      handle_confirm_alert(accept:)
      return wait_for_reload(item) if accept

      self
    end

    # Queries

    def entries
      comparison_rows.map { |item| normalized_text(item) }
    end

    private

    def find_entry(entry_text)
      comparison_rows.find { |item| normalized_text(item).include?(entry_text) }
    end

    def normalized_text(element)
      element.text.gsub(/\s+/, " ").strip
    end
  end
end
