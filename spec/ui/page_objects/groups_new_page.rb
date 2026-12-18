# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class GroupsNewPage < BasePage
    PATH = "/groups/new"
    HEADING = "Create a Group"

    # Elements

    def group_name_input
      wait.until { driver.find_element(id: "group-name") }
    end

    def create_group_button
      driver.find_element(css: 'main form[action="/groups"] button[type="submit"]')
    end

    # Actions

    def create_group(name:)
      fill_input("group-name", name)
      create_group_button.click
    end
  end
end
