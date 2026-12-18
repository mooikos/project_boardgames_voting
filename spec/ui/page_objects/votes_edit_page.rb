# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class VotesEditPage < BasePage
    PATH = "/edit"
    HEADING = "Edit Comparison"

    # Elements

    def outcome_radio(value)
      wait.until { driver.find_element(css: "input[name='outcome'][value='#{value}']") }
    end

    def save_change_button
      driver.find_element(css: 'main form input[name="_method"][value="patch"]')
        .find_element(xpath: "./..")
        .find_element(css: 'button[type="submit"]')
    end

    def delete_button
      driver.find_element(css: 'main form input[name="_method"][value="delete"]')
        .find_element(xpath: "./..")
        .find_element(css: 'button[type="submit"]')
    end

    # Actions

    def update_outcome(value)
      outcome_radio(value).click
      save_change_button.click
    end

    def delete(accept: true)
      delete_button.click
      handle_confirm_alert(accept:)
    end
  end
end
