# frozen_string_literal: true

module UiPages
  # Shared Selenium WebDriver helpers for page objects.
  class BasePage
    def initialize(driver:, base_url:, wait:)
      @driver = driver
      @base_url = base_url
      @wait = wait
    end

    def visit
      driver.navigate.to("#{base_url}#{self.class::PATH}")
      self
    end

    def current_url
      driver.current_url
    end

    def click_nav(label)
      link = wait.until { driver.find_element(link_text: label) }
      link.click
    end

    private

    attr_reader :driver, :base_url, :wait
  end
end
