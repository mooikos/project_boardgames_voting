# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class GroupInvitationsNewPage < BasePage
    PATH = "/invitations/new"
    HEADING = "Invite to"

    # Navigation

    def visit_group(group_id)
      driver.navigate.to("#{base_url}/groups/#{group_id}#{PATH}")
      self
    end

    def loaded?
      wait.until do
        driver.current_url.match?(%r{/groups/\d+/invitations/new(\?.*)?\z}) &&
          driver.find_element(css: "main h1").text.strip.start_with?(HEADING)
      end
    end

    # Elements

    def display_name_search_input
      wait.until { driver.find_element(id: "invite-query") }
    end

    def search_button
      driver.find_element(css: 'main form.search-bar button[type="submit"]')
    end

    def candidate_rows
      driver.find_elements(css: "main section.card ul.item-list li")
    end

    # Actions

    def search(query)
      input = display_name_search_input
      input.clear
      input.send_keys(query)
      search_button.click
      wait_for_reload(input)
    end

    def invite(display_name)
      row = find_candidate_row(display_name)
      row.find_element(css: 'button[type="submit"]').click
    end

    # Queries

    def candidate_names
      candidate_rows.map { |row| row.find_element(css: ".item-name").text.strip }
    end

    private

    def find_candidate_row(display_name)
      wait.until do
        candidate_rows.find { |row| row.text.include?(display_name) }
      end
    end

    def wait_for_reload(previous_element)
      wait.until { element_stale?(previous_element) }
      loaded?
      self
    end

    def element_stale?(element)
      element.displayed?
      false
    rescue Selenium::WebDriver::Error::StaleElementReferenceError
      true
    end
  end
end
