# frozen_string_literal: true

require "dotenv/load" if File.exist?(".env")
require "rspec/core/rake_task"
require "rubocop/rake_task"
require_relative "config/database"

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

# Database lifecycle tasks
namespace :db do
  desc "Create local development and test PostgreSQL databases if missing"
  task :create do
    %w[development test].each do |env|
      created = BoardgamesVoting::Database.create!(env:)
      db_name = BoardgamesVoting::Database.database_name(env:)
      if created
        puts "Created database #{db_name}"
      else
        puts "Database #{db_name} already exists"
      end
    end
  end

  desc "Run Sequel migrations for APP_ENV (default: development)"
  task :migrate do
    env = BoardgamesVoting::Database.current_env
    BoardgamesVoting::Database.migrate_env!(env:)
    puts "Migrated #{BoardgamesVoting::Database.database_name(env:)}"
  end

  desc "Create and migrate development and test databases"
  task prepare: :create do
    %w[development test].each do |env|
      BoardgamesVoting::Database.migrate_env!(env:)
      puts "Prepared #{BoardgamesVoting::Database.database_name(env:)}"
    end
  end
end

task default: "spec:fast"
