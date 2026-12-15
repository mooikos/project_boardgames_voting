# frozen_string_literal: true

require_relative "base_page"
require_relative "votes_edit_page"

module UiPages
  class VotesIndexPage < BasePage
    PATH = "/votes"
    HEADING = "My Comparisons"

    def entries
      driver.find_elements(css: "main ul li").map { |item| normalized_text(item) }
    end

    def filter_by_boardgame(game_name)
      select_element = wait.until { driver.find_element(id: "boardgame-filter") }
      Selenium::WebDriver::Support::Select.new(select_element).select_by(:text, game_name)
      driver.find_element(css: 'form[action="/votes"] button[type="submit"]').click
      self
    end

    def click_edit(entry_text)
      item = wait.until { find_entry(entry_text) }
      item.find_element(link_text: "Edit").click
      VotesEditPage.new(driver:, base_url:, wait:)
    end

    def click_delete(entry_text, accept: true)
      item = wait.until { find_entry(entry_text) }
      item.find_element(css: 'button[type="submit"]').click
      handle_confirm_alert(accept:)
      self
    end

    private

    def find_entry(entry_text)
      driver.find_elements(css: "main ul li").find { |item| normalized_text(item).include?(entry_text) }
    end

    def normalized_text(element)
      element.text.gsub(/\s+/, " ").strip
    end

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
