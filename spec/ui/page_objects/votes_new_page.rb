# frozen_string_literal: true

require_relative "base_page"
require_relative "rankings_page"

module UiPages
  class VotesNewPage < BasePage
    PATH = "/votes/new"
    HEADING = "Which would you rather play?"

    # Elements

    def boardgame_vote_buttons
      wait.until { current_vote_buttons }
    end

    def left_boardgame_vote_button
      boardgame_vote_buttons.first
    end

    def right_boardgame_vote_button
      boardgame_vote_buttons.last
    end

    def mark_unplayed_button(game_name)
      card = wait.until { find_card(game_name) }
      card.find_element(css: 'form[action="/users/me/unplayed"] button[type="submit"]')
    end

    def bgg_link(game_name)
      card = wait.until { find_card(game_name) }
      card.find_element(css: 'a[href*="boardgamegeek.com"]')
    end

    def skip_pair_button
      wait.until { driver.find_element(css: '.matchup-footer button[type="submit"]') }
    end

    # Actions

    def choose(game_name)
      button = wait.until { boardgame_vote_buttons.find { |el| el.text.strip == game_name } }
      button.click
      self
    end

    def skip_pair
      skip_pair_button.click
      self
    end

    def mark_unplayed(game_name, accept: true)
      mark_unplayed_button(game_name).click
      handle_confirm_alert(accept:)
      self
    end

    def go_to_rankings
      click_nav("My Rankings")
      wait.until { driver.current_url.end_with?(RankingsPage::PATH) }
      RankingsPage.new(driver:, base_url:, wait:)
    end

    # Queries

    def displayed_game_names
      wait.until { current_game_names }
    end

    def completed?
      wait.until { driver.find_element(tag_name: "main").text.include?("All pairs compared!") }
    end

    private

    def current_vote_buttons
      buttons = driver.find_elements(css: '.vote-card form[action="/votes"] button[type="submit"]')
      return nil if buttons.empty?

      buttons
    rescue Selenium::WebDriver::Error::WebDriverError
      nil
    end

    def current_game_names
      buttons = current_vote_buttons
      return nil unless buttons

      buttons.map { |button| button.text.strip }
    rescue Selenium::WebDriver::Error::WebDriverError
      nil
    end

    def find_card(game_name)
      driver.find_elements(css: ".vote-card").find do |card|
        card.find_element(css: 'form[action="/votes"] button[type="submit"]').text.strip == game_name
      end
    end
  end
end
