# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class GroupShowPage < BasePage
    PATH = "/groups/"
    HEADING = "Members"

    # Navigation

    def visit_group(group_id)
      driver.navigate.to("#{base_url}#{PATH}#{group_id}")
      self
    end

    def loaded?
      wait.until do
        driver.current_url.match?(%r{/groups/\d+\z}) &&
          driver.find_element(css: "#group-members h2").text.strip.start_with?(HEADING)
      end
    end

    # Elements

    def combined_rankings_link
      wait.until { driver.find_element(css: 'main a[href$="/rankings"]') }
    end

    def invitations_link
      wait.until { driver.find_element(css: 'main a[href$="/invitations"]') }
    end

    def member_rows
      driver.find_elements(css: "#group-members ul.item-list li")
    end

    # Actions

    def click_combined_rankings
      combined_rankings_link.click
    end

    def click_invite_players
      invitations_link.click
    end

    def remove_member(display_name, accept: true)
      row = find_member_row(display_name)
      row.find_element(css: 'button[type="submit"]').click
      handle_confirm_alert(accept:)
    end

    def leave_group(accept: true)
      button = wait.until { find_leave_button }
      button.click
      handle_confirm_alert(accept:)
    end

    # Queries

    def group_name
      wait.until { driver.find_element(css: "main h1") }.text.strip
    end

    def member_entries
      member_rows.map { |item| item.text.strip }
    end

    private

    def find_member_row(display_name)
      wait.until do
        member_rows.find { |item| item.text.include?(display_name) }
      end
    end

    def find_leave_button
      driver.find_elements(css: '#group-members button[type="submit"]').find do |button|
        button.text.strip == "Leave group"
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
