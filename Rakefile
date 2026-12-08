# frozen_string_literal: true

require "rspec/core/rake_task"
require "rubocop/rake_task"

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

# Static analysis & security checks
namespace :quality do
  # Ruby linter (RuboCop + extensions)
  RuboCop::RakeTask.new(:lint)

  # Dependency CVE check (bundler-audit)
  desc "Check Gemfile.lock for known security advisories"
  task :audit do
    sh "bundle exec bundle-audit check --update"
  end

  # Run all quality checks
  desc "Run RuboCop and bundler-audit"
  task all: %i[lint audit]
end

task default: "spec:fast"
