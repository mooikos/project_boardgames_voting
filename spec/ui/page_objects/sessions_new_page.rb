# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class SessionsNewPage < BasePage
    PATH = "/sessions/new"
    HEADING = "Log in"

    # Elements

    def email_input
      wait.until { driver.find_element(id: "email") }
    end

    def password_input
      wait.until { driver.find_element(id: "password") }
    end

    def log_in_button
      driver.find_element(css: 'form[action="/sessions"] button[type="submit"]')
    end

    def error_alert
      wait.until { driver.find_element(css: '[role="alert"]') }
    end

    # Actions

    def log_in(email:, password:)
      fill_input("email", email)
      fill_input("password", password)
      log_in_button.click
    end

    # Queries

    def error_message
      error_alert.text
    end
  end
end
