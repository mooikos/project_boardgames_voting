# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class BoardgamesNewPage < BasePage
    PATH = "/boardgames/new"
    HEADING = "Add a boardgame"

    def search(query)
      input = wait.until { driver.find_element(id: "bgg-query") }
      input.clear
      input.send_keys(query)
      driver.find_element(css: '#bgg-search-form button[type="submit"]').click
    end

    def results
      wait.until { result_items }.map(&:text)
    end

    def click_add(game_name)
      item = wait.until { find_result_item(game_name) }
      item.find_element(css: 'button[type="submit"]').click
    end

    private

    def result_items
      items = driver.find_elements(css: "#bgg-search-results li")
      return nil if items.empty?

      items
    end

    def find_result_item(game_name)
      items = result_items
      return nil unless items

      items.find { |item| item.text.include?(game_name) }
    end
  end
end
