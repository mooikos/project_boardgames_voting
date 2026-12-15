# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class UsersGroupInvitationsPage < BasePage
    PATH = "/users/me/group_invitations"
    HEADING = "Group Invitations"

    def subtitle_text
      wait.until { driver.find_element(css: "main .subtitle") }.text.strip
    end

    def invitation_entries
      driver.find_elements(css: "main ul.item-list li").map { |item| item.text.strip }
    end

    def accept(group_name)
      click_action(group_name:, label: "Accept")
    end

    def decline(group_name)
      row = click_action(group_name:, label: "Decline")
      wait.until { element_stale?(row) }
      loaded?
      self
    end

    private

    def click_action(group_name:, label:)
      row = wait.until do
        driver.find_elements(css: "main ul.item-list li").find { |item| item.text.include?(group_name) }
      end
      button = row.find_elements(css: 'button[type="submit"]').find { |el| el.text.strip == label }
      button.click
      row
    end

    def element_stale?(element)
      element.displayed?
      false
    rescue Selenium::WebDriver::Error::StaleElementReferenceError
      true
    end
  end
end
