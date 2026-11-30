# frozen_string_literal: true

require_relative "lib/pairwise_voting/version"

Gem::Specification.new do |spec|
  # Gem identity & metadata
  spec.name = "pairwise_voting"
  spec.version = PairwiseVoting::VERSION
  spec.authors = ["PairwiseVoting Contributors"]
  spec.summary = "Framework-agnostic pairwise (head-to-head) voting and ranking engine."
  spec.description = <<~DESC.strip
    A reusable, zero-dependency Ruby library for per-voter pairwise comparisons
    (left/right choices, skips, per-voter item exclusions, history edits),
    pluggable scoring strategies, pluggable matchup selectors, and swappable
    storage repositories.
  DESC

  # Runtime constraints & packaged files
  spec.required_ruby_version = ">= 3.2"
  spec.files = Dir.chdir(__dir__) do
    Dir["lib/**/*.rb", "README.md"]
  end
  spec.require_paths = ["lib"]

  # Development dependencies
  spec.add_development_dependency "rspec", "~> 3.13"
end
