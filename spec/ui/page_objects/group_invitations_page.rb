# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class GroupInvitationsPage < BasePage
    PATH = "/invitations"
    HEADING = "Pending invitations"

    def visit_group(group_id)
      driver.navigate.to("#{base_url}/groups/#{group_id}#{PATH}")
      self
    end

    def loaded?
      wait.until do
        driver.current_url.match?(%r{/groups/\d+/invitations(\?.*)?\z}) &&
          driver.find_element(css: "main h2").text.strip == HEADING
      end
    end

    def search(query)
      input = wait.until { driver.find_element(id: "invite-query") }
      input.clear
      input.send_keys(query)
      driver.find_element(css: 'main form.search-bar button[type="submit"]').click
      wait_for_reload(input)
    end

    def candidate_names
      driver.find_elements(css: "main section.card ul.item-list li .item-name").map { |el| el.text.strip }
    end

    def invite(display_name)
      row = find_row("main section.card ul.item-list li", display_name)
      row.find_element(css: 'button[type="submit"]').click
      wait_for_reload(row)
    end

    def pending_entries
      driver.find_elements(css: "main section.section-spacer ul.item-list li").map { |el| el.text.strip }
    end

    def cancel_invitation(display_name)
      row = find_row("main section.section-spacer ul.item-list li", display_name)
      row.find_element(css: 'button[type="submit"]').click
      wait_for_reload(row)
    end

    private

    def find_row(selector, display_name)
      wait.until do
        driver.find_elements(css: selector).find { |item| item.text.include?(display_name) }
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
