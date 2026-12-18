# frozen_string_literal: true

# Match Puma thread pool size to DB_POOL_SIZE (default 5) on single-process Fly.io machines
threads_count = Integer(ENV.fetch("PUMA_THREADS", "5"), 10)
threads threads_count, threads_count

# Bind to the platform-assigned port (Fly.io defaults internal_port to 8080)
port Integer(ENV.fetch("PORT", "8080"), 10)

# Rack environment (development locally, production in containers)
environment ENV.fetch("RACK_ENV", "development")

# Keep single-process mode so in-memory rate limiters share unified state and RAM stays low
workers 0
