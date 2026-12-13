# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class BoardgamesNewPage < BasePage
    PATH = "/boardgames/new"
    HEADING = "Add a boardgame"

    def min_year_value
      wait.until { driver.find_element(id: "bgg-min-year") }.attribute("value")
    end

    def exclude_expansions_checked?
      wait.until { driver.find_element(id: "bgg-exclude-expansions") }.selected?
    end

    def apply_filters(min_year:, max_year:, exclude_expansions:)
      fill_input("bgg-min-year", min_year)
      fill_input("bgg-max-year", max_year)
      checkbox = wait.until { driver.find_element(id: "bgg-exclude-expansions") }
      checkbox.click if checkbox.selected? != exclude_expansions
    end

    def search(query)
      fill_input("bgg-query", query)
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

    def fill_input(element_id, value)
      input = wait.until { driver.find_element(id: element_id) }
      input.clear
      input.send_keys(value.to_s) unless value.to_s.empty?
    end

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
