# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class BoardgamesNewPage < BasePage
    PATH = "/boardgames/new"
    HEADING = "Add a boardgame"

    # Elements

    def query_input
      wait.until { driver.find_element(id: "bgg-query") }
    end

    def min_year_input
      wait.until { driver.find_element(id: "bgg-min-year") }
    end

    def max_year_input
      wait.until { driver.find_element(id: "bgg-max-year") }
    end

    def exclude_expansions_checkbox
      wait.until { driver.find_element(id: "bgg-exclude-expansions") }
    end

    def search_button
      driver.find_element(css: '#bgg-search-form button[type="submit"]')
    end

    def search_result_rows
      wait.until { result_items }
    end

    # Actions

    def apply_filters(min_year:, max_year:, exclude_expansions:)
      fill_input("bgg-min-year", min_year)
      fill_input("bgg-max-year", max_year)
      checkbox = exclude_expansions_checkbox
      checkbox.click if checkbox.selected? != exclude_expansions
    end

    def search(query)
      fill_input("bgg-query", query)
      search_button.click
    end

    def click_add(game_name)
      item = wait.until { find_result_item(game_name) }
      item.find_element(css: 'button[type="submit"]').click
    end

    # Queries

    def min_year_value
      min_year_input.attribute("value")
    end

    def exclude_expansions_checked?
      exclude_expansions_checkbox.selected?
    end

    def results
      search_result_rows.map(&:text)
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
