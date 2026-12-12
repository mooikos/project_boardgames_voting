# frozen_string_literal: true

require "puma"
require "puma/log_writer"
require "selenium-webdriver"

# Boots a Rack app on an ephemeral local Puma port and yields a Selenium Chrome WebDriver.
module SeleniumServer
  IGNORED_WAIT_ERRORS = [
    Selenium::WebDriver::Error::NoSuchElementError,
    Selenium::WebDriver::Error::StaleElementReferenceError
  ].freeze

  def with_browser(rack_app)
    server = Puma::Server.new(rack_app, nil, log_writer: Puma::LogWriter.null)
    port = server.add_tcp_listener("127.0.0.1", 0).addr[1]
    server.run
    driver = build_chrome_driver
    yield driver, "http://127.0.0.1:#{port}", build_wait
  rescue Selenium::WebDriver::Error::TimeoutError => e
    raise e, timeout_message(driver, e)
  ensure
    driver&.quit
    server&.stop(true)
  end

  private

  def build_wait
    Selenium::WebDriver::Wait.new(timeout: 5, ignore: IGNORED_WAIT_ERRORS)
  end

  def timeout_message(driver, error)
    "#{error.message} (url=#{driver.current_url}, heading=#{current_heading(driver).inspect})"
  end

  def current_heading(driver)
    driver.find_element(tag_name: "h1").text.strip
  rescue Selenium::WebDriver::Error::WebDriverError
    nil
  end

  def build_chrome_driver
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new") unless ENV["HEADLESS"] == "0"
    options.add_argument("--window-size=1280,900")
    # Prevent Chrome's credential service from intercepting login form fields in tests
    options.add_preference("credentials_enable_service", false)
    Selenium::WebDriver.for(:chrome, options: options)
  end
end
