# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class GroupsPage < BasePage
    PATH = "/groups"
    HEADING = "Game Groups"

    def group_names
      driver.find_elements(css: "main ul.item-list li .item-name").map { |element| element.text.strip }
    end

    def pending_invitations_text
      wait.until { driver.find_element(css: 'a[href="/users/me/group_invitations"]') }.text.strip
    end

    def click_new_group
      wait.until { driver.find_element(css: 'a[href="/groups/new"]') }.click
    end

    def click_pending_invitations
      wait.until { driver.find_element(css: 'a[href="/users/me/group_invitations"]') }.click
    end

    def open_group(name)
      wait.until { driver.find_element(link_text: name) }.click
    end
  end
end
