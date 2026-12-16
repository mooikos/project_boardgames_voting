# frozen_string_literal: true

# Supplies a valid Rack::Protection::AuthenticityToken header & session key for Rack::Test specs.
module RackCsrfHelper
  def test_csrf_secret
    @test_csrf_secret ||= Rack::Protection::AuthenticityToken.random_token
  end

  def csrf_session(extra = {})
    { csrf: test_csrf_secret }.merge(extra)
  end

  def apply_test_csrf
    env "rack.session", csrf_session
    header "X-CSRF-Token", Rack::Protection::AuthenticityToken.token(csrf_session)
  end
end

RSpec.configure do |config|
  config.include RackCsrfHelper
  config.before { apply_test_csrf if respond_to?(:header) }
end

RSpec.shared_context "with sample voting app" do
  subject(:app) do
    db = TEST_DB
    client = bgg_client

    Class.new(BoardgamesVoting::Web) do
      set :environment, :test
      set :raise_errors, true
      set :show_exceptions, false
      set :db, db
      set :bgg_client, client
    end
  end

  let(:boardgames_repo) { BoardgamesVoting::Boardgames::Repository.new(TEST_DB) }
  let(:bgg_client) { instance_double(BoardgamesVoting::Bgg::Client) }
  let(:wingspan) { boardgames_repo.create(bgg_id: 266_192, name: "Wingspan") }
  let(:azul) { boardgames_repo.create(bgg_id: 230_802, name: "Azul") }

  before { [wingspan, azul] }

  def votes_repo
    app.votes_repo
  end

  def default_user_password
    "bgv-local-test-pass-948271"
  end

  def default_user
    @default_user ||= app.authenticator.register(
      email: "player@example.test",
      password: default_user_password,
      display_name: "Player"
    )
  end

  def sign_in(user = default_user)
    env "rack.session", csrf_session(user_id: user.id)
  end

  def sign_out
    env "rack.session", csrf_session
  end

  def build_vote(left, right, outcome:)
    matchup = PairwiseVoting::Matchup.new(left_id: left.id, right_id: right.id)
    PairwiseVoting::Vote.new(matchup:, outcome:)
  end

  def record_vote(left, right, outcome:, voter: default_user)
    votes_repo.record(voter_id: voter.id, vote: build_vote(left, right, outcome:))
  end
end
