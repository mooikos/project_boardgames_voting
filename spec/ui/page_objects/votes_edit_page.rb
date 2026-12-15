# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class VotesEditPage < BasePage
    PATH = "/edit"
    HEADING = "Edit Comparison"

    def update_outcome(value)
      radio = wait.until { driver.find_element(css: "input[name='outcome'][value='#{value}']") }
      radio.click
      driver.find_element(css: 'main form input[name="_method"][value="patch"]')
        .find_element(xpath: "./..")
        .find_element(css: 'button[type="submit"]')
        .click
    end

    def delete(accept: true)
      driver.find_element(css: 'main form input[name="_method"][value="delete"]')
        .find_element(xpath: "./..")
        .find_element(css: 'button[type="submit"]')
        .click
      handle_confirm_alert(accept:)
    end

    private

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
