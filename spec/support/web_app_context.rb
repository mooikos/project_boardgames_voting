# frozen_string_literal: true

RSpec.shared_context "with sample voting app" do
  subject(:app) do
    catalog = games
    recorded_votes = votes

    Class.new(BoardgamesVoting::Web) do
      set :environment, :test
      set :raise_errors, true
      set :show_exceptions, false
      set :games, catalog
      set :votes, recorded_votes
    end
  end

  let(:wingspan) { { id: 1, name: "Wingspan" } }
  let(:azul) { { id: 2, name: "Azul" } }
  let(:brass) { { id: 3, name: "Brass: Birmingham" } }
  let(:games) { [wingspan, azul] }
  let(:votes) { [] }

  def build_vote(left, right, outcome:)
    matchup = PairwiseVoting::Matchup.new(left_id: left[:id], right_id: right[:id])
    PairwiseVoting::Vote.new(matchup:, outcome:)
  end
end
