# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class GroupRecommenderPage < BasePage
    PATH = "/groups/"
    HEADING = "Recommender"

    # Navigation

    def visit_group(group_id)
      driver.navigate.to("#{base_url}#{PATH}#{group_id}/recommender")
      self
    end

    def loaded?
      wait.until do
        driver.current_url.match?(%r{/groups/\d+/recommender(\?.*)?\z}) &&
          driver.find_element(css: 'nav.group-tabs a[aria-current="page"]').text.strip == HEADING
      end
    end

    # Elements

    def group_details_link
      wait.until do
        driver.find_elements(css: "nav.group-tabs a").find { |link| link.text.strip == "Members" }
      end
    end

    def participant_checkbox(display_name)
      label = wait.until do
        driver.find_elements(css: ".participant-list label").find { |el| el.text.strip == display_name }
      end
      label.find_element(css: 'input[type="checkbox"]')
    end

    def owned_only_checkbox = wait.until { driver.find_element(id: "recommender-owned-only") }
    def owned_reminder_callout = driver.find_elements(css: "main .callout-info").first
    def game_filters_summary = collapsible_summary("Game filters")
    def scoring_weights_summary = collapsible_summary("Scoring weights")
    def preference_weight_input = wait.until { driver.find_element(id: "weight-preference") }
    def vote_boost_weight_input = wait.until { driver.find_element(id: "weight-vote-boost") }
    def unplayed_weight_input = wait.until { driver.find_element(id: "weight-unplayed") }
    def play_recency_weight_input = wait.until { driver.find_element(id: "weight-play-recency") }
    def update_button = driver.find_element(css: 'main form button[type="submit"]')
    def ranking_rows = driver.find_elements(css: "main ol.item-list li")
    def help_guide_link = wait.until { help_panel.find_element(css: 'a[href$="/recommender/guide"]') }

    def weights_guide_link
      wait.until { driver.find_element(css: 'details.collapsible-section a[href$="/recommender/guide"]') }
    end

    def log_play_link(game_name)
      row = wait.until { ranking_rows.find { |item| item.text.include?(game_name) } }
      row.find_element(css: 'a[href*="/plays/new"]')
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

    def enter_play_recency_weight(value)
      fill_input("weight-play-recency", value)
      self
    end

    def click_log_play(game_name)
      log_play_link(game_name).click
    end

    def submit_filters
      button = update_button
      button.click
      wait_for_reload(button)
    end

    def click_group_details
      group_details_link.click
    end

    def click_help_guide_link
      help_guide_link.click
    end

    def click_weights_guide_link
      weights_guide_link.click
    end

    # Queries

    def ranking_entries
      ranking_rows.map { |item| item.text.strip }
    end

    def owned_reminder_visible?
      !owned_reminder_callout.nil?
    end

    private

    def collapsible_summary(label)
      wait.until do
        driver.find_elements(css: "details.collapsible-section summary").find { |el| el.text.include?(label) }
      end
    end
  end
end
