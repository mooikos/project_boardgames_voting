# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class GroupRecommenderPage < BasePage
    PATH = "/groups/"
    HEADING = "Game Recommender"

    # Navigation

    def visit_group(group_id)
      driver.navigate.to("#{base_url}#{PATH}#{group_id}/recommender")
      self
    end

    def loaded?
      wait.until do
        driver.current_url.match?(%r{/groups/\d+/recommender(\?.*)?\z}) &&
          driver.find_element(css: "main h1").text.include?(HEADING)
      end
    end

    # Elements

    def group_details_link
      wait.until { driver.find_element(css: 'main a[href^="/groups/"]') }
    end

    def participant_checkbox(display_name)
      label = wait.until do
        driver.find_elements(css: ".participant-list label").find { |el| el.text.strip == display_name }
      end
      label.find_element(css: 'input[type="checkbox"]')
    end

    def owned_only_checkbox
      wait.until { driver.find_element(id: "recommender-owned-only") }
    end

    def owned_reminder_callout
      driver.find_elements(css: "main .callout-info").first
    end

    def game_filters_summary
      wait.until do
        driver.find_elements(css: "details.collapsible-section summary").find do |el|
          el.text.include?("Game filters")
        end
      end
    end

    def scoring_weights_summary
      wait.until do
        driver.find_elements(css: "details.collapsible-section summary").find do |el|
          el.text.include?("Scoring weights")
        end
      end
    end

    def preference_weight_input
      wait.until { driver.find_element(id: "weight-preference") }
    end

    def vote_boost_weight_input
      wait.until { driver.find_element(id: "weight-vote-boost") }
    end

    def unplayed_weight_input
      wait.until { driver.find_element(id: "weight-unplayed") }
    end

    def update_button
      driver.find_element(css: 'main form button[type="submit"]')
    end

    def ranking_rows
      driver.find_elements(css: "main ol.item-list li")
    end

    # Actions

    def toggle_participant(display_name)
      participant_checkbox(display_name).click
      self
    end

    def toggle_owned_only
      owned_only_checkbox.click
      self
    end

    def open_game_filters
      game_filters_summary.click
      wait.until { owned_only_checkbox.displayed? }
      self
    end

    def open_scoring_weights
      scoring_weights_summary.click
      wait.until { unplayed_weight_input.displayed? }
      self
    end

    def enter_vote_boost_weight(value)
      fill_input("weight-vote-boost", value)
      self
    end

    def enter_unplayed_weight(value)
      fill_input("weight-unplayed", value)
      self
    end

    def submit_filters
      button = update_button
      button.click
      wait_for_reload(button)
    end

    def click_group_details
      group_details_link.click
    end

    # Queries

    def ranking_entries
      ranking_rows.map { |item| item.text.strip }
    end

    def owned_reminder_visible?
      !owned_reminder_callout.nil?
    end
  end
end
