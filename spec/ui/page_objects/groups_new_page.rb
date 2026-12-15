# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class GroupsNewPage < BasePage
    PATH = "/groups/new"
    HEADING = "Create a Group"

    def create_group(name:)
      input = wait.until { driver.find_element(id: "group-name") }
      input.clear
      input.send_keys(name)
      driver.find_element(css: 'main form[action="/groups"] button[type="submit"]').click
    end
  end
end
