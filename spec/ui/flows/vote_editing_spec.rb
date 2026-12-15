# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/votes_index_page"

RSpec.describe "Flow: Vote Editing" do
  include SeleniumServer
  include UiLoginHelper

  include_context "with sample voting app"

  let(:brass) { boardgames_repo.create(bgg_id: 224_517, name: "Brass: Birmingham") }

  before do
    record_vote(wingspan, azul, outcome: :left)
    record_vote(azul, brass, outcome: :left)
  end

  it "filters comparisons on /votes, updates an outcome on /votes/:id/edit, and shows the change on /votes" do
    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      history_page = UiPages::VotesIndexPage.new(driver:, base_url:, wait:)
      history_page.visit
      expect(history_page).to be_loaded

      history_page.filter_by_boardgame(brass.name)
      wait.until { history_page.entries.size == 1 }
      edit_page = history_page.click_edit("Preferred #{azul.name} over #{brass.name}")
      expect(edit_page).to be_loaded

      edit_page.update_outcome("right")
      expect(history_page).to be_loaded
      expect(history_page.entries.join(" | ")).to include("Preferred #{brass.name} over #{azul.name}")
    end
  end
end
