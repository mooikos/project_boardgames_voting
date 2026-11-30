# frozen_string_literal: true

require "rspec/core/rake_task"

# Main project test suite
RSpec::Core::RakeTask.new(:spec) do |t|
  t.pattern = "spec/**/*_spec.rb"
end

task default: :spec
