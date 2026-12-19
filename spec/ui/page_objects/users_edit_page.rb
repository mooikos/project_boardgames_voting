# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class UsersEditPage < BasePage
    PATH = "/users/me/edit"
    HEADING = "Account Settings"

    # Elements

    def email_input
      wait.until { driver.find_element(id: "account-email") }
    end

    def display_name_input
      wait.until { driver.find_element(id: "display-name") }
    end

    def save_button
      driver.find_element(css: 'main form button[type="submit"]')
    end

    # Actions

    def update_display_name(display_name)
      fill_input("display-name", display_name)
      button = save_button
      button.click
      wait_for_reload(button)
    end

    # Queries

    def notice_text
      wait.until { driver.find_element(css: "main .notice") }.text.strip
    end
  end
end
