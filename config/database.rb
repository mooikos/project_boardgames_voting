# frozen_string_literal: true

require "sequel"

module BoardgamesVoting
  module Database
    DEFAULT_HOST = "localhost"
    DEFAULT_PORT = 5432
    DEFAULT_USER = "boardgames_voting_user"
    DEFAULT_PASSWORD = "boardgames_voting_password"
    DEFAULT_POOL_SIZE = 5
    CONNECTION_VALIDATION_TIMEOUT = 30
    DROPPABLE_ENVS = %w[development test].freeze
    CONNECTION_MUTEX = Mutex.new

    def self.database_name(env: current_env)
      "boardgames_voting_#{env}"
    end

    def self.current_env
      ENV["APP_ENV"] || ENV["RACK_ENV"] || "development"
    end

    def self.connection_options(env: current_env)
      url = configured_url(env:)
      return url if url

      local_connection_options(env:)
    end

    def self.pool_size
      Integer(ENV.fetch("DB_POOL_SIZE", DEFAULT_POOL_SIZE))
    end

    def self.connect(env: current_env)
      Sequel.default_timezone = :utc
      db = Sequel.connect(connection_options(env:), max_connections: pool_size)
      db.extension(:connection_validator)
      db.pool.connection_validation_timeout = CONNECTION_VALIDATION_TIMEOUT
      db
    end

    def self.connection
      CONNECTION_MUTEX.synchronize do
        @connection ||= connect
      end
    end

    def self.disconnect!
      CONNECTION_MUTEX.synchronize do
        @connection&.disconnect
        @connection = nil
      end
    end

    def self.create!(env: current_env)
      options = connection_options(env:)
      return unless options.is_a?(Hash)

      db_name = options[:database]
      Sequel.connect(options.merge(database: "postgres")) do |admin_db|
        next unless admin_db[:pg_database].where(datname: db_name).empty?

        admin_db.run(%(CREATE DATABASE "#{db_name}"))
      end
    end

    def self.drop!(env:)
      unless DROPPABLE_ENVS.include?(env.to_s)
        raise ArgumentError, "Refusing to drop non-local database environment: #{env.inspect}"
      end

      options = connection_options(env:)
      return unless options.is_a?(Hash)

      Sequel.connect(options.merge(database: "postgres")) do |admin_db|
        admin_db.run(%(DROP DATABASE IF EXISTS "#{options[:database]}" WITH (FORCE)))
      end
    end

    def self.migrations_path
      File.expand_path("../db/migrations", __dir__)
    end

    def self.migrate!(db = connect, target: nil)
      Sequel.extension :migration
      Sequel::Migrator.run(db, migrations_path, target:)
    end

    def self.migrate_env!(env: current_env)
      db = connect(env:)
      migrate!(db)
    ensure
      db&.disconnect
    end

    def self.configured_url(env:)
      env_key = if env.to_s == "test"
                  "TEST_DATABASE_URL"
                else
                  "DATABASE_URL"
                end
      value = ENV.fetch(env_key, "")
      return nil if value.empty?

      value
    end
    private_class_method :configured_url

    def self.local_connection_options(env:)
      {
        adapter: "postgres",
        host: ENV.fetch("PGHOST", DEFAULT_HOST),
        port: Integer(ENV.fetch("PGPORT", DEFAULT_PORT)),
        user: ENV.fetch("PGUSER", DEFAULT_USER),
        password: ENV.fetch("PGPASSWORD", DEFAULT_PASSWORD),
        database: database_name(env:)
      }
    end
    private_class_method :local_connection_options
  end
end
