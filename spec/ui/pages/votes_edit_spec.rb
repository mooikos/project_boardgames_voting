# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/votes_edit_page"
require_relative "../page_objects/votes_index_page"

RSpec.describe "Page: /votes/:id/edit" do
  include SeleniumServer
  include UiLoginHelper

  include_context "with sample voting app"

  it "confirms before deleting a comparison from /votes/:id/edit" do
    record_vote(wingspan, azul, outcome: :left)
    recorded = votes_repo.list_for_voter(voter_id: default_user.id).first

    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      driver.navigate.to("#{base_url}/votes/#{recorded.id}/edit")
      edit_page = UiPages::VotesEditPage.new(driver:, base_url:, wait:)
      expect(edit_page).to be_loaded

      edit_page.delete(accept: false)
      expect(edit_page).to be_loaded

      edit_page.delete(accept: true)
      history_page = UiPages::VotesIndexPage.new(driver:, base_url:, wait:)
      expect(history_page).to be_loaded
      expect(history_page.entries).to be_empty
    end
  end
end
