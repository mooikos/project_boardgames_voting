# frozen_string_literal: true

# Load local .env variables when present (development/test)
if File.exist?(".env")
  begin
    require "dotenv/load"
  rescue LoadError
    # dotenv is only installed in development/test groups
  end
end

# Application entry point
require_relative "app/web"

# Rack application
run BoardgamesVoting::Web
