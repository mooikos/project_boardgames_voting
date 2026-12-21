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

  describe "GET /privacy" do
    it "is publicly accessible without login and escapes configured operator contact safely" do
      with_operator_env("OPERATOR_NAME" => "Alice <Admin>", "OPERATOR_CONTACT_EMAIL" => "privacy@example.test") do
        get "/privacy"
      end

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include(
        "Privacy Notice",
        "Alice &lt;Admin&gt;",
        "mailto:privacy@example.test",
        "boardgames_voting.session",
        "cf.geekdo-images.com"
      )
    end

    it "renders natural contact copy when only OPERATOR_CONTACT_EMAIL is configured" do
      with_operator_env("OPERATOR_NAME" => "", "OPERATOR_CONTACT_EMAIL" => "privacy@example.test") do
        get "/privacy"
      end

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include(
        "For privacy questions or data requests, contact", "mailto:privacy@example.test"
      )
      expect(last_response.body).not_to include("This application is operated by")
    end
  end
end
