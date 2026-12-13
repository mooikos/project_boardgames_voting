# frozen_string_literal: true

require_relative "base_page"
require_relative "rankings_page"

module UiPages
  class VotesNewPage < BasePage
    PATH = "/votes/new"
    HEADING = "Which would you rather play?"

    def choose(game_name)
      button = wait.until do
        driver.find_elements(css: "button[type='submit']").find { |el| el.text.strip == game_name }
      end
      button.click
      self
    end

    def completed?
      wait.until { driver.find_element(tag_name: "main").text.include?("All pairs compared!") }
    end

    def go_to_rankings
      click_nav("My Rankings")
      wait.until { driver.current_url.end_with?(RankingsPage::PATH) }
      RankingsPage.new(driver: driver, base_url: base_url, wait: wait)
    end
  end
end
