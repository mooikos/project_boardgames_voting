# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class GroupInvitationsPage < BasePage
    PATH = "/invitations"
    HEADING = "Pending invitations"

    # Navigation

    def visit_group(group_id)
      driver.navigate.to("#{base_url}/groups/#{group_id}#{PATH}")
      self
    end

    def loaded?
      wait.until do
        driver.current_url.match?(%r{/groups/\d+/invitations\z}) &&
          driver.find_element(css: "#pending-invitations h2").text.strip == HEADING
      end
    end

    # Elements

    def invite_players_link
      wait.until { driver.find_element(css: 'main a[href$="/invitations/new"]') }
    end

    def pending_invitation_rows
      driver.find_elements(css: "#pending-invitations ul.item-list li")
    end

    def activity_rows
      driver.find_elements(css: "#group-activity ul.item-list li")
    end

    # Actions

    def click_invite_players
      invite_players_link.click
    end

    def cancel_invitation(display_name)
      row = find_pending_row(display_name)
      row.find_element(css: 'button[type="submit"]').click
      wait_for_reload(row)
    end

    # Queries

    def pending_entries
      pending_invitation_rows.map { |el| el.text.strip }
    end

    def activity_entries
      activity_rows.map { |el| el.text.strip }
    end

    private

    def find_pending_row(display_name)
      wait.until do
        pending_invitation_rows.find { |item| item.text.include?(display_name) }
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
