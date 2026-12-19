# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class BoardgamesPage < BasePage
    PATH = "/boardgames"
    HEADING = "Boardgames"

    # Navigation

    def loaded?
      wait.until do
        driver.current_url.match?(%r{/boardgames(\?.*)?\z}) &&
          driver.find_element(tag_name: "h1").text.strip == HEADING
      end
    end

    # Elements

    def add_boardgame_link
      wait.until { driver.find_element(css: 'main a[href="/boardgames/new"]') }
    end

    def owned_only_checkbox
      wait.until { driver.find_element(id: "owned-only-filter") }
    end

    def boardgame_rows
      wait.until { non_empty_elements("main ul.item-list li") }
    end

    def bgg_link_elements
      wait.until { non_empty_elements('main ul.item-list li a[href*="boardgamegeek.com"]') }
    end

    def owned_checkbox(game_name)
      row = wait.until { find_row(game_name) }
      row.find_element(css: 'input[type="checkbox"]')
    end

    def expansion_players_select(game_name)
      row = wait.until { find_row(game_name) }
      row.find_element(css: 'select[name="expanded_max_players"]')
    end

    # Actions

    def toggle_owned(game_name)
      checkbox = owned_checkbox(game_name)
      checkbox.click
      wait_for_reload(checkbox)
    end

    def select_expanded_max_players(game_name, value)
      select_el = expansion_players_select(game_name)
      Selenium::WebDriver::Support::Select.new(select_el).select_by(:value, value.to_s)
      wait_for_reload(select_el)
    end

    def toggle_owned_only
      checkbox = owned_only_checkbox
      checkbox.click
      wait_for_reload(checkbox)
    end

    # Queries

    def entries
      boardgame_rows.map(&:text)
    end

    def bgg_links
      bgg_link_elements.map { |link| link.attribute("href") }
    end

    def owned?(game_name)
      owned_checkbox(game_name).selected?
    end

    private

    def find_row(game_name)
      boardgame_rows.find { |row| row.text.include?(game_name) }
    end

    def non_empty_elements(css_selector)
      elements = driver.find_elements(css: css_selector)
      return nil if elements.empty?

      elements
    end
  end
end
