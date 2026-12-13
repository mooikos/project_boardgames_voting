# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class SessionsNewPage < BasePage
    PATH = "/sessions/new"
    HEADING = "Log in"

    def log_in(email:, password:)
      fill_input("email", email)
      fill_input("password", password)
      driver.find_element(css: 'form[action="/sessions"] button[type="submit"]').click
    end

    def error_message
      wait.until { driver.find_element(css: '[role="alert"]') }.text
    end

    private

    def fill_input(id, value)
      field = wait.until { driver.find_element(id:) }
      field.clear
      field.send_keys(value)
    end
  end
end
