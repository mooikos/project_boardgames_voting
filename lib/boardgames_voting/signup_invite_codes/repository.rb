# frozen_string_literal: true

require "digest"
require "securerandom"

module BoardgamesVoting
  module SignupInviteCodes
    Counts = Data.define(:available, :used, :total)

    class Repository
      ALPHABET = "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"
      SEGMENT_LENGTH = 4
      SEGMENT_COUNT = 3

      def initialize(db)
        @db = db
      end

      def generate(count: 1)
        raise ArgumentError, "Count must be positive" unless count.is_a?(Integer) && count.positive?

        now = Time.now.utc
        Array.new(count) { insert_random_code(now:) }
      end

      def available?(code)
        digest = digest_code(code)
        return false unless digest

        !invite_codes.where(code_digest: digest, used_by_user_id: nil).empty?
      end

      def claim?(code:, user_id:)
        digest = digest_code(code)
        return false unless digest

        updated = invite_codes
          .where(code_digest: digest, used_by_user_id: nil)
          .update(used_by_user_id: user_id, used_at: Time.now.utc)
        updated == 1
      end

      def counts
        total = invite_codes.count
        available = invite_codes.where(used_by_user_id: nil).count
        Counts.new(available:, used: total - available, total:)
      end

      private

      def invite_codes
        @db[:signup_invite_codes]
      end

      def insert_random_code(now:)
        code = random_code
        invite_codes.insert(code_digest: digest_code(code), created_at: now)
        code
      rescue Sequel::UniqueConstraintViolation
        retry
      end

      def random_code
        Array.new(SEGMENT_COUNT) { random_segment }.join("-")
      end

      def random_segment
        Array.new(SEGMENT_LENGTH) { ALPHABET[SecureRandom.random_number(ALPHABET.length)] }.join
      end

      def digest_code(raw_code)
        normalized = raw_code.to_s.strip.upcase
        return nil if normalized.empty?

        Digest::SHA256.hexdigest(normalized)
      end
    end
  end
end
