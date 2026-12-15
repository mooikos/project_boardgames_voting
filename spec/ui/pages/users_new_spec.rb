# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../page_objects/users_new_page"

RSpec.describe "Page: /users/new" do
  include SeleniumServer

  include_context "with sample voting app"

  it "renders the sign-up form and shows an error when the email is already registered" do
    with_browser(app) do |driver, base_url, wait|
      users_new_page = UiPages::UsersNewPage.new(driver:, base_url:, wait:)
      users_new_page.visit
      expect(users_new_page).to be_loaded

      users_new_page.sign_up(display_name: "Duplicate", email: default_user.email, password: default_user_password)

      expect(users_new_page.error_message).to eq("An account with that email already exists.")
    end
  end
end
