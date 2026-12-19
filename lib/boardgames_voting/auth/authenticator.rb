# frozen_string_literal: true

require "bcrypt"
require "sequel"
require_relative "types"

module BoardgamesVoting
  module Auth
    class Authenticator
      MIN_PASSWORD_LENGTH = 8
      MAX_PASSWORD_BYTES = 72
      MAX_DISPLAY_NAME_LENGTH = 80
      MAX_EMAIL_LENGTH = 254
      EMAIL_PATTERN = /\A[^@\s]+@[^@\s]+\.[^@\s]+\z/

      def initialize(users_repo:, bcrypt_cost: default_bcrypt_cost)
        @users_repo = users_repo
        @bcrypt_cost = bcrypt_cost
      end

      def register(email:, password:, display_name:)
        normalized_email = normalize_email(email)
        normalized_name = display_name.to_s.strip
        validate_registration!(email: normalized_email, password: password.to_s, display_name: normalized_name)

        password_digest = BCrypt::Password.create(password.to_s, cost: @bcrypt_cost).to_s
        @users_repo.create(email: normalized_email, password_digest:, display_name: normalized_name)
      rescue Sequel::UniqueConstraintViolation
        raise DuplicateEmailError, "An account with that email already exists."
      end

      def authenticate(email:, password:)
        credentials = @users_repo.find_credentials_by_email(normalize_email(email))
        unless credentials && valid_password?(credentials.password_digest, password.to_s)
          raise InvalidCredentialsError, "Invalid email or password."
        end

        credentials.user
      end

      def find_user(id)
        @users_repo.find(id)
      end

      def update_display_name(user_id:, display_name:)
        normalized_name = display_name.to_s.strip
        validate_display_name!(normalized_name)
        @users_repo.update_display_name(id: user_id, display_name: normalized_name)
      end

      private

      def default_bcrypt_cost
        if ENV["APP_ENV"] == "test"
          BCrypt::Engine::MIN_COST
        else
          BCrypt::Engine::DEFAULT_COST
        end
      end

      def normalize_email(email)
        email.to_s.strip.downcase
      end

      def validate_registration!(email:, password:, display_name:)
        validate_display_name!(display_name)
        validate_email!(email)
        validate_password!(password)
      end

      def validate_display_name!(display_name)
        raise ValidationError, "Display name is required." if display_name.empty?
        return unless display_name.length > MAX_DISPLAY_NAME_LENGTH

        raise ValidationError, "Display name must be at most #{MAX_DISPLAY_NAME_LENGTH} characters."
      end

      def validate_email!(email)
        return if email.length <= MAX_EMAIL_LENGTH && EMAIL_PATTERN.match?(email)

        raise ValidationError, "Please enter a valid email address."
      end

      def validate_password!(password)
        if password.length < MIN_PASSWORD_LENGTH
          raise ValidationError, "Password must be at least #{MIN_PASSWORD_LENGTH} characters."
        end

        return unless password.bytesize > MAX_PASSWORD_BYTES

        raise ValidationError, "Password must be at most #{MAX_PASSWORD_BYTES} bytes."
      end

      def valid_password?(password_digest, password)
        BCrypt::Password.new(password_digest) == password
      rescue BCrypt::Errors::InvalidHash
        false
      end
    end
  end
end
