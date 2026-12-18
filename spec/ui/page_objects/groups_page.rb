# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class GroupsPage < BasePage
    PATH = "/groups"
    HEADING = "Game Groups"

    # Elements

    def pending_invitations_link
      wait.until { driver.find_element(css: 'a[href="/users/me/group_invitations"]') }
    end

    def new_group_link
      wait.until { driver.find_element(css: 'a[href="/groups/new"]') }
    end

    def group_rows
      driver.find_elements(css: "main ul.item-list li")
    end

    def game_recommender_link(group_name)
      row = wait.until { group_rows.find { |item| item.text.include?(group_name) } }
      row.find_element(css: 'a[href$="/recommender"]')
    end

    # Actions

    def click_new_group
      new_group_link.click
    end

    def click_pending_invitations
      pending_invitations_link.click
    end

    def open_group(name)
      wait.until { driver.find_element(link_text: name) }.click
    end

    # Queries

    def group_names
      group_rows.map { |row| row.find_element(css: ".item-name").text.strip }
    end

    def pending_invitations_text
      pending_invitations_link.text.strip
    end
  end
end
