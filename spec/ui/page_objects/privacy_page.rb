# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class PrivacyPage < BasePage
    PATH = "/privacy"
    HEADING = "Privacy Notice"

    # Elements

    def footer_link(label)
      wait.until do
        driver.find_elements(css: "footer.app-footer a").find { |link| link.text.strip == label }
      end
    end

    # Actions

    def click_footer_link(label)
      footer_link(label).click
      self
    end

    # Queries

    def main_text
      wait.until { driver.find_element(tag_name: "main") }.text
    end
  end
end
