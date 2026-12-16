# frozen_string_literal: true

# Load local .env variables when present (development/test)
if File.exist?(".env")
  begin
    require "dotenv/load"
  rescue LoadError
    # dotenv is only installed in development/test groups
  end
end

# Application entry point & edge security middlewares
require_relative "app/web"
require_relative "lib/boardgames_voting/security/ip_rate_limiter"
require_relative "lib/boardgames_voting/security/request_body_limiter"

# Reject oversized request payloads before Rack/Sinatra parses form parameters
use BoardgamesVoting::Security::RequestBodyLimiter

# Enforce layered per-IP rate limits outside the automated test environment
unless ENV["RACK_ENV"] == "test"
  use BoardgamesVoting::Security::IpRateLimiter,
      trust_fly_header: ENV["RACK_ENV"] == "production"
end

# Rack application
run BoardgamesVoting::Web
