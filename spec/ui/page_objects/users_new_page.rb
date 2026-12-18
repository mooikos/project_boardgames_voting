# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class UsersNewPage < BasePage
    PATH = "/users/new"
    HEADING = "Sign up"

    # Elements

    def display_name_input
      wait.until { driver.find_element(id: "display-name") }
    end

    def email_input
      wait.until { driver.find_element(id: "email") }
    end

    def password_input
      wait.until { driver.find_element(id: "password") }
    end

    def sign_up_button
      driver.find_element(css: 'form[action="/users"] button[type="submit"]')
    end

    def error_alert
      wait.until { driver.find_element(css: '[role="alert"]') }
    end

    # Actions

    def sign_up(display_name:, email:, password:)
      fill_input("display-name", display_name)
      fill_input("email", email)
      fill_input("password", password)
      sign_up_button.click
    end

    # Queries

    def error_message
      error_alert.text
    end
  end
end
