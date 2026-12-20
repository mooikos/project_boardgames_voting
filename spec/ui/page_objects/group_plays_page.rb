# frozen_string_literal: true

require_relative "base_page"

module UiPages
  class GroupPlaysPage < BasePage
    PATH = "/groups/"
    HEADING = "Play history"

    # Navigation

    def visit_group(group_id)
      driver.navigate.to("#{base_url}#{PATH}#{group_id}/plays")
      self
    end

    def loaded?
      wait.until do
        driver.current_url.match?(%r{/groups/\d+/plays(\?.*)?\z}) &&
          driver.find_element(css: 'nav.group-tabs a[aria-current="page"]').text.strip == HEADING
      end
    end

    # Elements

    def log_play_link
      wait.until { driver.find_element(css: 'main a[href$="/plays/new"]') }
    end

    def recommender_link
      wait.until { driver.find_element(css: 'main a[href$="/recommender"]') }
    end

    def play_rows
      driver.find_elements(css: "main ul.item-list li")
    end

    # Actions

    def click_log_play
      log_play_link.click
    end

    def click_recommender
      recommender_link.click
    end

    def delete_play(game_name, accept: true)
      row = wait.until { play_rows.find { |item| item.text.include?(game_name) } }
      row.find_element(css: 'button[type="submit"]').click
      handle_confirm_alert(accept:)
      wait_for_reload(row) if accept
      self
    end

    # Queries

    def notice_text
      wait.until { driver.find_element(css: "main .notice") }.text.strip
    end

    def play_entries
      play_rows.map { |item| item.text.strip }
    end
  end
end
