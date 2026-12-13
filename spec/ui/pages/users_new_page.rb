# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class UsersNewPage < BasePage
    PATH = "/users/new"
    HEADING = "Sign up"

    def sign_up(display_name:, email:, password:)
      fill_input("display-name", display_name)
      fill_input("email", email)
      fill_input("password", password)
      driver.find_element(css: 'form[action="/users"] button[type="submit"]').click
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
