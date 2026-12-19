# frozen_string_literal: true

module UiPages
  # Shared Selenium WebDriver helpers for page objects.
  # Each subclass acts as living UI documentation grouped into
  # Navigation, Elements, Actions, and Queries.
  class BasePage
    def initialize(driver:, base_url:, wait:)
      @driver = driver
      @base_url = base_url
      @wait = wait
    end

    # Navigation

    def visit
      driver.navigate.to("#{base_url}#{self.class::PATH}")
      self
    end

    def current_url
      driver.current_url
    end

    def loaded?
      wait.until do
        driver.current_url.end_with?(self.class::PATH) &&
          driver.find_element(tag_name: "h1").text.strip == self.class::HEADING
      end
    end

    # Elements

    def mobile_menu_toggle
      wait.until { driver.find_element(css: "nav button.nav-toggle") }
    end

    def account_menu_trigger
      wait.until { driver.find_element(css: "nav summary.nav-account-trigger") }
    end

    def nav_link(label)
      wait.until do
        driver.find_elements(css: "nav a").find { |link| link.text.strip.start_with?(label) }
      end
    end

    def log_out_button
      wait.until { driver.find_element(css: 'form[action="/sessions"] button[type="submit"]') }
    end

    def help_toggle
      wait.until { driver.find_element(css: "main summary.help-trigger") }
    end

    def help_panel
      wait.until { driver.find_element(css: "main .help-panel") }
    end

    # Actions

    def open_mobile_menu
      mobile_menu_toggle.click
      wait.until { driver.find_element(css: "nav.app-nav.is-open .nav-panel").displayed? }
      self
    end

    def open_account_menu
      return self if log_out_button.displayed?

      account_menu_trigger.click
      wait.until { log_out_button.displayed? }
      self
    end

    def click_nav(label)
      nav_link(label).click
    end

    def click_account_link(label)
      open_account_menu
      nav_link(label).click
    end

    def click_log_out
      open_account_menu
      log_out_button.click
    end

    def open_help
      help_toggle.click
      wait.until { help_panel.displayed? }
      self
    end

    # Queries

    def nav_text
      wait.until { driver.find_element(tag_name: "nav") }.text
    end

    private

    attr_reader :driver, :base_url, :wait

    def fill_input(element_id, value)
      field = wait.until { driver.find_element(id: element_id) }
      field.clear
      field.send_keys(value.to_s) unless value.to_s.empty?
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

    def wait_for_reload(previous_element)
      wait.until { element_stale?(previous_element) }
      loaded?
      self
    end

    def element_stale?(element)
      element.displayed?
      false
    rescue Selenium::WebDriver::Error::StaleElementReferenceError
      true
    end
  end
end
