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
    wait = Selenium::WebDriver::Wait.new(timeout: 5, ignore: IGNORED_WAIT_ERRORS)

    yield driver, "http://127.0.0.1:#{port}", wait
  ensure
    driver&.quit
    server&.stop(true)
  end

  private

  def build_chrome_driver
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new") unless ENV["HEADLESS"] == "0"
    options.add_argument("--window-size=1280,900")
    Selenium::WebDriver.for(:chrome, options: options)
  end
end
