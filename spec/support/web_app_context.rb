# frozen_string_literal: true

RSpec.shared_context "with sample voting app" do
  subject(:app) do
    db = TEST_DB
    repo = boardgames_repo
    client = bgg_client
    recorded_votes = votes

    Class.new(BoardgamesVoting::Web) do
      set :environment, :test
      set :raise_errors, true
      set :show_exceptions, false
      set :db, db
      set :boardgames_repo, repo
      set :bgg_client, client
      set :votes, recorded_votes
    end
  end

  let(:boardgames_repo) { BoardgamesVoting::Boardgames::Repository.new(TEST_DB) }
  let(:bgg_client) { instance_double(BoardgamesVoting::Bgg::Client) }
  let(:wingspan) { boardgames_repo.create(bgg_id: 266_192, name: "Wingspan") }
  let(:azul) { boardgames_repo.create(bgg_id: 230_802, name: "Azul") }
  let(:votes) { [] }

  before { [wingspan, azul] }

  def build_vote(left, right, outcome:)
    matchup = PairwiseVoting::Matchup.new(left_id: left.id, right_id: right.id)
    PairwiseVoting::Vote.new(matchup:, outcome:)
  end
end
