# frozen_string_literal: true

# Application entry point
require_relative "app/web"

# Rack application
run BoardgamesVoting::Web
