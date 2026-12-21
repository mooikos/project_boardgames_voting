# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Web do
  include Rack::Test::Methods

  include_context "with sample voting app"

  def with_operator_env(values)
    previous = values.keys.to_h { |key| [key, ENV.fetch(key, nil)] }
    values.each { |key, value| ENV[key] = value }
    yield
  ensure
    previous.each { |key, value| value.nil? ? ENV.delete(key) : ENV[key] = value }
  end

  describe "GET /legal" do
    it "is publicly accessible without login and renders configured provider details" do
      with_operator_env(
        "OPERATOR_NAME" => "Alice Example",
        "OPERATOR_ADDRESS" => "Musterstrasse 1\n10115 Berlin",
        "OPERATOR_CONTACT_EMAIL" => "legal@example.test"
      ) do
        get "/legal"
      end

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include(
        "Legal Notice",
        "Alice Example",
        "Musterstrasse 1",
        "mailto:legal@example.test",
        'href="/privacy"'
      )
    end
  end
end
