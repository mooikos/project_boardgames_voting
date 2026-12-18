# frozen_string_literal: true

begin
  require "dotenv/load" if File.exist?(".env")
rescue LoadError
  # dotenv is only installed in development/test
end

require_relative "config/database"
require_relative "lib/boardgames_voting/bgg/client"
require_relative "lib/boardgames_voting/boardgames/repository"
require_relative "lib/boardgames_voting/signup_invite_codes/repository"

# Development & test tasks (skipped in production containers without dev/test gems)
begin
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
rescue LoadError
  # Dev/test Rake tasks are omitted when running with production-only gems
end

# Database lifecycle tasks
namespace :db do
  desc "Create local development and test PostgreSQL databases if missing"
  task :create do
    %w[development test].each { |env| BoardgamesVoting::Database.create!(env:) }
  end

  desc "Drop local development and test PostgreSQL databases"
  task :drop do
    %w[development test].each { |env| BoardgamesVoting::Database.drop!(env:) }
  end

  desc "Run Sequel migrations for APP_ENV (default: development)"
  task :migrate do
    BoardgamesVoting::Database.migrate_env!
  end

  desc "Create and migrate development and test databases"
  task prepare: :create do
    %w[development test].each { |env| BoardgamesVoting::Database.migrate_env!(env:) }
  end

  desc "Drop, recreate, and migrate local development and test databases"
  task reset: %i[drop prepare]
end

# Single-use registration invite code operator tasks
namespace :invites do
  desc "Generate N single-use signup invite codes (default: 1)"
  task :generate, [:count] do |_task, args|
    count = Integer(args[:count] || "1", 10)
    repo = BoardgamesVoting::SignupInviteCodes::Repository.new(BoardgamesVoting::Database.connection)
    codes = repo.generate(count:)
    puts "Generated #{codes.size} single-use signup invite code(s):"
    codes.each { |code| puts "  #{code}" }
  end

  desc "Show available and used signup invite code counts"
  task :status do
    repo = BoardgamesVoting::SignupInviteCodes::Repository.new(BoardgamesVoting::Database.connection)
    counts = repo.counts
    puts "Signup invite codes — available: #{counts.available}, used: #{counts.used}, total: #{counts.total}"
  end
end

# BoardGameGeek metadata backfill tasks
namespace :bgg do
  desc "Backfill cached BGG players, duration, and complexity for boardgames missing metadata"
  task :backfill_metadata do
    repo = BoardgamesVoting::Boardgames::Repository.new(BoardgamesVoting::Database.connection)
    missing_ids = repo.bgg_ids_missing_metadata
    if missing_ids.empty?
      puts "All boardgames already have cached BGG metadata."
      next
    end

    details_list = BoardgamesVoting::Bgg::Client.new.fetch_games(bgg_ids: missing_ids)
    details_list.each { |details| repo.update_metadata(bgg_id: details.bgg_id, metadata: details.metadata) }
    puts "Updated BGG metadata for #{details_list.size} of #{missing_ids.size} boardgame(s)."
  end
end
