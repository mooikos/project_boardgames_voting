# frozen_string_literal: true

require "rspec/core/rake_task"

# Project test suites
namespace :spec do
  # Fast unit & request specs (excludes browser UI specs)
  RSpec::Core::RakeTask.new(:fast) do |t|
    t.pattern = "spec/**/*_spec.rb"
    t.exclude_pattern = "spec/ui/**/*_spec.rb"
  end

  # Browser UI specs (Selenium WebDriver + Chrome; set HEADLESS=0 to watch live)
  RSpec::Core::RakeTask.new(:ui) do |t|
    t.pattern = "spec/ui/**/*_spec.rb"
  end

  # Full project test suite
  RSpec::Core::RakeTask.new(:all) do |t|
    t.pattern = "spec/**/*_spec.rb"
  end
end

task default: "spec:fast"
