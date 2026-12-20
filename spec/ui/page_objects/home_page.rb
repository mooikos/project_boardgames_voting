# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class HomePage < BasePage
    PATH = "/"
    HEADING = "Which would you rather play?"

    # Navigation

    def loaded?
      wait.until do
        driver.current_url.match?(%r{\Ahttps?://[^/]+/\z}) &&
          driver.find_element(css: "main h1").text.strip == HEADING
      end
    end

    # Elements

    def mockup_game_buttons
      wait.until { driver.find_elements(css: "main .vote-card a.vote-primary-link") }
    end

    def browse_catalog_link
      wait.until { driver.find_element(css: 'main a[href="/boardgames"]') }
    end

    # Actions

    def click_mockup_game(name)
      button = wait.until { mockup_game_buttons.find { |el| el.text.strip == name } }
      button.click
    end

    # Queries

    def mockup_game_names
      mockup_game_buttons.map { |el| el.text.strip }
    end
  end
end
