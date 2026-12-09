# frozen_string_literal: true

source "https://rubygems.org"

# Web framework & server
gem "puma", "~> 8.1"
gem "rackup", "~> 2.2"
gem "sinatra", "~> 4.1"

# Database
gem "pg", "~> 1.5"
gem "sequel", "~> 5.80"

# Authentication & XML parsing
gem "bcrypt", "~> 3.1"
gem "rexml", "~> 3.4"

# Development & test
group :development, :test do
  gem "dotenv", "~> 3.1"
  gem "rack-test", "~> 2.2"
  gem "rake", "~> 13.2"
  gem "rspec", "~> 3.13"
  gem "webmock", "~> 3.24", require: false

  # Browser UI testing
  gem "selenium-webdriver", "~> 4.27"

  # Static analysis & security
  gem "bundler-audit", "~> 0.9"
  gem "rubocop", "~> 1.75", require: false
  gem "rubocop-performance", "~> 1.25", require: false
  gem "rubocop-rake", "~> 0.7", require: false
  gem "rubocop-rspec", "~> 3.5", require: false
  gem "rubocop-sequel", "~> 0.4", require: false

  # Debugging
  gem "debug", "~> 1.10"
end
