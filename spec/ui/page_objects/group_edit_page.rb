# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class GroupEditPage < BasePage
    PATH = "/groups/"
    HEADING = "Edit Group"

    # Navigation

    def visit_group(group_id)
      driver.navigate.to("#{base_url}#{PATH}#{group_id}/edit")
      self
    end

    def loaded?
      wait.until do
        driver.current_url.match?(%r{/groups/\d+/edit\z}) &&
          driver.find_element(css: "main h1").text.strip == HEADING
      end
    end

    # Elements

    def name_input
      wait.until { driver.find_element(id: "group-name") }
    end

    def save_button
      driver.find_element(css: 'main form button[type="submit"]')
    end

    # Actions

    def rename_group(name:)
      fill_input("group-name", name)
      save_button.click
    end
  end
end
