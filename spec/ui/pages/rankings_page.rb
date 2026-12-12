# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class RankingsPage < BasePage
    PATH = "/rankings"
    HEADING = "Your Rankings"

    def entries
      wait.until { driver.find_elements(css: "ol li") }.map(&:text)
    end
  end
end
