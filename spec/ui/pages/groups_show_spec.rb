# frozen_string_literal: true

require_relative "../../support/selenium_server"
require_relative "../../support/ui_login_helper"
require_relative "../page_objects/group_show_page"

RSpec.describe "Page: /groups/:id" do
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

  it "displays summed rankings with unplayed context and lets a member remove another member" do
    with_browser(app) do |driver, base_url, wait|
      log_in_default_user(driver:, base_url:, wait:)
      show_page = UiPages::GroupShowPage.new(driver:, base_url:, wait:)
      show_page.visit_group(group.id)

      expect(show_page).to be_loaded
      expect(show_page.ranking_entries.first).to include(azul.name, "2 of 2 members compared", "score: 1")
      expect(show_page.ranking_entries[1]).to include(wingspan.name, "1 of 2 members compared", "1 hasn't played")

      show_page.remove_member("Bob")

      expect(show_page).to be_loaded
      expect(show_page.member_entries.join(" ")).not_to include("Bob")
    end
  end
end
