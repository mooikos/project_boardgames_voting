# frozen_string_literal: true

RSpec.describe BoardgamesVoting::Database do
  after { described_class.disconnect! }

  describe ".connection" do
    it "reuses the same memoized Sequel connection pool across repeated calls" do
      first_connection = described_class.connection
      second_connection = described_class.connection

      expect(second_connection).to be(first_connection)
      expect(first_connection.pool.max_size).to eq(described_class.pool_size)
    end
  end

  describe ".disconnect!" do
    it "disconnects and clears the memoized connection" do
      first_connection = described_class.connection
      described_class.disconnect!
      second_connection = described_class.connection

      expect(second_connection).not_to be(first_connection)
    end
  end
end
