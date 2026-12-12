# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class CatalogPage < BasePage
    PATH = "/catalog"
    HEADING = "Catalog"

    def entries
      wait.until { non_empty_elements("main ul li") }.map(&:text)
    end

    def bgg_links
      wait.until { non_empty_elements('main ul li a[href*="boardgamegeek.com"]') }
        .map { |link| link.attribute("href") }
    end

    private

    def non_empty_elements(css_selector)
      elements = driver.find_elements(css: css_selector)
      return nil if elements.empty?

      elements
    end
  end
end
