# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/group_rankings_page"

RSpec.describe "Page: /groups/:group_id/rankings" do
  include SeleniumServer
  include UiLoginHelper

  include_context "with sample voting app"

  let(:bob) do
    app.authenticator.register(email: "bob@example.test", password: default_user_password, display_name: "Bob")
  end
  let(:group) { app.groups_repo.create(name: "Friday Night", creator_id: default_user.id) }

  before do
    brass = boardgames_repo.create(bgg_id: 224_517, name: "Brass: Birmingham")
    app.groups_repo.add_member(group_id: group.id, user_id: bob.id)
    record_vote(wingspan, azul, outcome: :left)
    record_vote(wingspan, brass, outcome: :left)
    record_vote(azul, brass, outcome: :left, voter: bob)
    app.users_unplayed_repo.mark(user_id: bob.id, boardgame_id: wingspan.id)
  end

  it "displays normalized combined group rankings with unplayed context" do
    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      rankings_page = UiPages::GroupRankingsPage.new(driver:, base_url:, wait:)
      rankings_page.visit_group(group.id)

      expect(rankings_page).to be_loaded
      expect(rankings_page.ranking_entries.first).to include(azul.name, "2 of 2 members compared", "score: 1")
      expect(rankings_page.ranking_entries[1]).to include(wingspan.name, "1 of 2 members compared", "1 hasn't played")
    end
  end
end
