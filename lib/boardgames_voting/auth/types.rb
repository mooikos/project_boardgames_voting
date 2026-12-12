# frozen_string_literal: true

module BoardgamesVoting
  module Auth
    class Error < StandardError; end
    class ValidationError < Error; end
    class DuplicateEmailError < Error; end
    class InvalidCredentialsError < Error; end

    User = Data.define(:id, :email, :display_name)
  end
end
