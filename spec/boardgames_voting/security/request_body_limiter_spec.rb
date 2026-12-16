# frozen_string_literal: true

require "rack/mock"
require_relative "../../../lib/boardgames_voting/security/request_body_limiter"

RSpec.describe BoardgamesVoting::Security::RequestBodyLimiter do
  let(:inner_app) do
    app = Object.new
    app.define_singleton_method(:call) do |env|
      body = env["rack.input"].read
      [200, { "content-type" => "text/plain" }, [body]]
    end
    app
  end

  it "forwards request bodies within the byte limit intact" do
    request = Rack::MockRequest.new(described_class.new(inner_app, max_bytes: 16))
    response = request.post("/groups", input: "name=Friday")

    expect(response.status).to eq(200)
    expect(response.body).to eq("name=Friday")
  end

  it "returns 413 when Content-Length exceeds max_bytes" do
    request = Rack::MockRequest.new(described_class.new(inner_app, max_bytes: 16))
    response = request.post("/groups", input: "x" * 17)

    expect(response.status).to eq(413)
    expect(response.body).to include("too large")
  end

  it "returns 413 when a chunked body without Content-Length exceeds max_bytes" do
    middleware = described_class.new(inner_app, max_bytes: 16)
    env = Rack::MockRequest.env_for("/groups", method: "POST", input: "x" * 17)
    env.delete("CONTENT_LENGTH")

    status, _headers, body = middleware.call(env)

    expect(status).to eq(413)
    expect(body.join).to include("too large")
  end
end
