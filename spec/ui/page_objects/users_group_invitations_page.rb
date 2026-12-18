# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class UsersGroupInvitationsPage < BasePage
    PATH = "/users/me/group_invitations"
    HEADING = "Group Invitations"

    # Elements

    def subtitle_element
      wait.until { driver.find_element(css: "main .subtitle") }
    end

    def invitation_rows
      driver.find_elements(css: "main ul.item-list li")
    end

    # Actions

    def accept(group_name)
      click_action(group_name:, label: "Accept")
    end

    def decline(group_name)
      row = click_action(group_name:, label: "Decline")
      wait_for_reload(row)
    end

    # Queries

    def subtitle_text
      subtitle_element.text.strip
    end

    def invitation_entries
      invitation_rows.map { |item| item.text.strip }
    end

    private

    def click_action(group_name:, label:)
      row = wait.until { invitation_rows.find { |item| item.text.include?(group_name) } }
      button = row.find_elements(css: 'button[type="submit"]').find { |el| el.text.strip == label }
      button.click
      row
    end
  end
end
