# frozen_string_literal: true

require_relative "../ui/page_objects/sessions_new_page"
require_relative "../ui/page_objects/votes_new_page"

# Shared Selenium helper for signing in the default test user before page/flow specs.
module UiLoginHelper
  def log_in_default_user(driver:, base_url:, wait:)
    sessions_new_page = UiPages::SessionsNewPage.new(driver:, base_url:, wait:)
    sessions_new_page.visit
    sessions_new_page.log_in(email: default_user.email, password: default_user_password)
    expect(UiPages::VotesNewPage.new(driver:, base_url:, wait:)).to be_loaded
  end
end
