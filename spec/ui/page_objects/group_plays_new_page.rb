# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class GroupPlaysNewPage < BasePage
    PATH = "/groups/"
    HEADING = "Log a Play"

    # Navigation

    def visit_group(group_id)
      driver.navigate.to("#{base_url}#{PATH}#{group_id}/plays/new")
      self
    end

    def loaded?
      wait.until do
        driver.current_url.match?(%r{/groups/\d+/plays/new(\?.*)?\z}) &&
          driver.find_element(css: "main h1").text.strip == HEADING
      end
    end

    # Elements

    def boardgame_select
      wait.until { driver.find_element(id: "play-boardgame") }
    end

    def notes_input
      wait.until { driver.find_element(id: "play-notes") }
    end

    def submit_button
      driver.find_element(css: 'main form button[type="submit"]')
    end

    # Actions

    def log_play(notes: nil)
      fill_input("play-notes", notes) unless notes.nil?
      submit_button.click
    end

    # Queries

    def selected_boardgame_name
      Selenium::WebDriver::Support::Select.new(boardgame_select).first_selected_option.text.strip
    end
  end
end
