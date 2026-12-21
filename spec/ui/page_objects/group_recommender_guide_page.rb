# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class GroupRecommenderGuidePage < BasePage
    PATH = "/groups/"
    HEADING = "How Recommendations Are Scored"

    # Navigation

    def visit_group(group_id)
      driver.navigate.to("#{base_url}#{PATH}#{group_id}/recommender/guide")
      self
    end

    def loaded?
      wait.until do
        driver.current_url.match?(%r{/groups/\d+/recommender/guide(\?[^#]*)?(#.*)?\z}) &&
          driver.find_element(tag_name: "h1").text.strip == HEADING
      end
    end

    # Elements

    def back_to_recommender_link
      wait.until { driver.find_element(css: 'main a.breadcrumb-link[href$="/recommender"]') }
    end

    def participant_checkbox(display_name)
      label = wait.until do
        driver.find_elements(css: "#sandbox .participant-list label").find { |el| el.text.include?(display_name) }
      end
      label.find_element(css: 'input[type="checkbox"]')
    end

    def update_button = driver.find_element(css: '#sandbox form button[type="submit"]')
    def sandbox_summary = wait.until { driver.find_element(css: "#sandbox .sandbox-summary") }
    def ranking_rows = driver.find_elements(css: "#sandbox ol.item-list li")

    # Actions

    def toggle_participant(display_name)
      participant_checkbox(display_name).click
      self
    end

    def enter_play_recency_weight(value)
      fill_input("weight-play-recency", value)
      self
    end

    def enter_unplayed_weight(value)
      fill_input("weight-unplayed", value)
      self
    end

    def submit_sandbox
      button = update_button
      button.click
      wait_for_reload(button)
    end

    def click_back_to_recommender
      back_to_recommender_link.click
    end

    # Queries

    def ranking_entries
      ranking_rows.map { |item| item.text.strip }
    end

    def summary_text
      sandbox_summary.text.strip
    end
  end
end
