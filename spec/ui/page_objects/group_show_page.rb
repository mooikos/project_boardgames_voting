# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class GroupShowPage < BasePage
    PATH = "/groups/"
    HEADING = "Group Rankings"

    def visit_group(group_id)
      driver.navigate.to("#{base_url}#{PATH}#{group_id}")
      self
    end

    def loaded?
      wait.until do
        driver.current_url.match?(%r{/groups/\d+\z}) &&
          driver.find_element(css: "main h2").text.strip == HEADING
      end
    end

    def group_name
      wait.until { driver.find_element(css: "main h1") }.text.strip
    end

    def ranking_entries
      driver.find_elements(css: "main ol.item-list li").map { |item| item.text.strip }
    end

    def member_entries
      driver.find_elements(css: "main section.section-spacer ul.item-list li").map { |item| item.text.strip }
    end

    def click_invite_players
      wait.until { driver.find_element(css: 'main a[href$="/invitations"]') }.click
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

    private

    def find_member_row(display_name)
      wait.until do
        driver.find_elements(css: "main section.section-spacer ul.item-list li").find do |item|
          item.text.include?(display_name)
        end
      end
    end

    def find_leave_button
      driver.find_elements(css: 'main section.section-spacer button[type="submit"]').find do |button|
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
