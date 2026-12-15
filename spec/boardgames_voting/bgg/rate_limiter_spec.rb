# frozen_string_literal: true

require_relative "../../../lib/boardgames_voting/bgg/rate_limiter"

RSpec.describe BoardgamesVoting::Bgg::RateLimiter do
  subject(:rate_limiter) { described_class.new(max_requests: 2, window_seconds: 60, clock: method(:current_time)) }

  let(:now) { Time.utc(2026, 1, 1, 12, 0, 0) }

  def current_time
    @current_time ||= now
  end

  def advance_seconds(seconds)
    @current_time = current_time + seconds
  end

  describe "#allow?" do
    it "allows requests up to max_requests and blocks excess requests within the window" do
      expect(rate_limiter.allow?(1)).to be(true)
      expect(rate_limiter.allow?(1)).to be(true)
      expect(rate_limiter.allow?(1)).to be(false)
    end

    it "tracks limits independently per user key" do
      2.times { rate_limiter.allow?(1) }

      expect(rate_limiter.allow?(1)).to be(false)
      expect(rate_limiter.allow?(2)).to be(true)
    end

    it "allows requests again after the window elapses" do
      2.times { rate_limiter.allow?(1) }
      advance_seconds(61)

      expect(rate_limiter.allow?(1)).to be(true)
    end
  end

  describe "#retry_after_seconds" do
    it "returns 0 when under the limit and remaining seconds when rate-limited" do
      expect(rate_limiter.retry_after_seconds(1)).to eq(0)

      rate_limiter.allow?(1)
      advance_seconds(20)
      rate_limiter.allow?(1)

      expect(rate_limiter.retry_after_seconds(1)).to eq(40)
    end
  end
end
