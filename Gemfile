# frozen_string_literal: true

source "https://rubygems.org"

# Local gems
gem "pairwise_voting", path: "gems/pairwise_voting"

# Web framework & server
gem "puma", "~> 6.6"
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

  # Browser UI testing
  gem "selenium-webdriver", "~> 4.27"
end
