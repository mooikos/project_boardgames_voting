# frozen_string_literal: true

require_relative "base_page"
require_relative "rankings_page"

module UiPages
  class VotesNewPage < BasePage
    PATH = "/votes/new"
    HEADING = "Which would you rather play?"

    def choose(game_name)
      button = wait.until do
        driver.find_elements(css: 'form[action="/votes"] button[type="submit"]')
          .find { |el| el.text.strip == game_name }
      end
      button.click
      self
    end

    def skip_pair
      button = wait.until { driver.find_element(css: '.matchup-footer button[type="submit"]') }
      button.click
      self
    end

    def displayed_game_names
      wait.until { current_game_names }
    end

    def mark_unplayed(game_name, accept: true)
      card = wait.until { find_card(game_name) }
      card.find_element(css: 'form[action="/users/me/unplayed"] button[type="submit"]').click
      handle_confirm_alert(accept:)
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

    private

    def current_game_names
      buttons = driver.find_elements(css: '.vote-card form[action="/votes"] button[type="submit"]')
      return nil if buttons.empty?

      buttons.map { |button| button.text.strip }
    rescue Selenium::WebDriver::Error::WebDriverError
      nil
    end

    def find_card(game_name)
      driver.find_elements(css: ".vote-card").find do |card|
        card.find_element(css: 'form[action="/votes"] button[type="submit"]').text.strip == game_name
      end
    end

    def handle_confirm_alert(accept:)
      alert = wait.until { active_alert }
      if accept
        alert.accept
      else
        alert.dismiss
      end
    end

    def active_alert
      driver.switch_to.alert
    rescue Selenium::WebDriver::Error::NoSuchAlertError
      nil
    end
  end
end
