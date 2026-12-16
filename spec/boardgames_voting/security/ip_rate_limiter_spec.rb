# frozen_string_literal: true

require "rack/mock"
require_relative "../../../lib/boardgames_voting/security/ip_rate_limiter"

RSpec.describe BoardgamesVoting::Security::IpRateLimiter do
  let(:current_time) { [Time.utc(2026, 12, 16, 12, 0, 0)] }
  let(:fake_clock) do
    clock = Object.new
    time_box = current_time
    clock.define_singleton_method(:call) { time_box.first }
    clock
  end
  let(:inner_app) do
    app = Object.new
    app.define_singleton_method(:call) { |_env| [200, { "content-type" => "text/plain" }, ["ok"]] }
    app
  end

  def build_middleware(limits: { auth: 2, write: 3, global: 5 }, trust_fly_header: false)
    described_class.new(inner_app, limits:, window_seconds: 60, trust_fly_header:, clock: fake_clock)
  end

  it "evicts the oldest key in SlidingWindowLimiter when max_keys is reached" do
    limiter = BoardgamesVoting::Security::SlidingWindowLimiter.new(
      max_requests: 1,
      window_seconds: 60,
      max_keys: 2,
      clock: fake_clock
    )

    expect(limiter.check("10.0.0.1").allowed).to be(true)
    expect(limiter.check("10.0.0.2").allowed).to be(true)
    expect(limiter.check("10.0.0.3").allowed).to be(true)
    expect(limiter.check("10.0.0.1").allowed).to be(true)
  end

  it "enforces strict limits on auth submissions and recovers after the window elapses" do
    request = Rack::MockRequest.new(build_middleware)

    expect(request.post("/sessions", "REMOTE_ADDR" => "1.2.3.4").status).to eq(200)
    expect(request.post("/users", "REMOTE_ADDR" => "1.2.3.4").status).to eq(200)

    blocked = request.post("/sessions", "REMOTE_ADDR" => "1.2.3.4")
    expect(blocked.status).to eq(429)
    expect(blocked.headers["retry-after"].to_i).to be >= 1

    current_time[0] += 61
    expect(request.post("/sessions", "REMOTE_ADDR" => "1.2.3.4").status).to eq(200)
  end

  it "returns JSON 429 on /bgg/search when the write/search bucket is exceeded" do
    request = Rack::MockRequest.new(build_middleware(limits: { auth: 10, write: 1, global: 10 }))

    expect(request.get("/bgg/search?query=catan", "REMOTE_ADDR" => "1.2.3.4").status).to eq(200)
    blocked = request.get("/bgg/search?query=azul", "REMOTE_ADDR" => "1.2.3.4")

    expect(blocked.status).to eq(429)
    expect(blocked.headers["content-type"]).to include("application/json")
    expect(JSON.parse(blocked.body)["error"]).to include("Too many requests")
  end

  it "exempts /up healthchecks and static assets from global rate limiting" do
    request = Rack::MockRequest.new(build_middleware(limits: { auth: 1, write: 1, global: 1 }))

    expect(request.get("/boardgames", "REMOTE_ADDR" => "1.2.3.4").status).to eq(200)
    expect(request.get("/boardgames", "REMOTE_ADDR" => "1.2.3.4").status).to eq(429)
    expect(request.get("/up", "REMOTE_ADDR" => "1.2.3.4").status).to eq(200)
    expect(request.get("/stylesheets/app.css", "REMOTE_ADDR" => "1.2.3.4").status).to eq(200)
  end

  it "uses Fly-Client-IP only when trust_fly_header is enabled" do
    limits = { auth: 1, write: 1, global: 1 }
    untrusted = Rack::MockRequest.new(build_middleware(limits:, trust_fly_header: false))
    env_a = { "REMOTE_ADDR" => "10.0.0.1", "HTTP_FLY_CLIENT_IP" => "9.9.9.1" }
    env_b = { "REMOTE_ADDR" => "10.0.0.1", "HTTP_FLY_CLIENT_IP" => "9.9.9.2" }
    expect(untrusted.get("/boardgames", env_a).status).to eq(200)
    expect(untrusted.get("/boardgames", env_b).status).to eq(429)

    trusted = Rack::MockRequest.new(build_middleware(limits:, trust_fly_header: true))
    expect(trusted.get("/boardgames", env_a).status).to eq(200)
    expect(trusted.get("/boardgames", env_b).status).to eq(200)
  end
end
