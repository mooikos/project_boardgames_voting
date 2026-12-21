# frozen_string_literal: true

module BoardgamesVoting
  OperatorInfo = Data.define(:name, :contact_email, :address) do
    def self.from_env(env = ENV)
      new(
        name: env.fetch("OPERATOR_NAME", "").strip,
        contact_email: env.fetch("OPERATOR_CONTACT_EMAIL", "").strip,
        address: env.fetch("OPERATOR_ADDRESS", "").strip
      )
    end

    def any_configured?
      !name.empty? || !contact_email.empty? || !address.empty?
    end
  end
end
