# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class GroupRankingsPage < BasePage
    PATH = "/groups/"
    HEADING = "Combined Rankings"

    # Navigation

    def visit_group(group_id)
      driver.navigate.to("#{base_url}#{PATH}#{group_id}/rankings")
      self
    end

    def loaded?
      wait.until do
        driver.current_url.match?(%r{/groups/\d+/rankings\z}) &&
          driver.find_element(css: "main h1").text.include?(HEADING)
      end
    end

    # Elements

    def group_details_link
      wait.until { driver.find_element(css: 'main a[href^="/groups/"]') }
    end

    def ranking_rows
      driver.find_elements(css: "main ol.item-list li")
    end

    # Actions

    def click_group_details
      group_details_link.click
    end

    # Queries

    def ranking_entries
      ranking_rows.map { |item| item.text.strip }
    end
  end
end
