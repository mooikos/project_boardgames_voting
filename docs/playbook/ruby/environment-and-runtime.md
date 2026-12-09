# Ruby Environment & Runtime Setup

Standard choices for Ruby version management, Bundler dependencies, `.gitignore`, and environment variables.

## 1. Ruby Version Pinning (`asdf`)

- Pin the exact Ruby version in `.tool-versions` so every developer machine and CI environment runs the same interpreter (choose the latest stable Ruby release when bootstrapping a new project).

## 2. `.gitignore`

- Group ignored paths under concise, generic category headers (`# Backups`, `# Bundler`, `# Environment variables`, `# macOS`, `# Logs`) rather than project-specific prose so the file stays immediately scannable and reusable.

## 3. Dependency Management (`Gemfile`)

- Group gems by architectural role with short category headers (web server/framework, database, development/test, browser UI testing, static analysis & security, debugging).
- Use pessimistic version constraints (`~>`) to accept bugfix/security updates without unexpected breaking major upgrades, and verify selected versions against `bundler-audit` when adding or upgrading gems.
- Mark linter gems with `require: false` so they are only loaded when running lint tasks, keeping app boot and fast specs snappy.

## 4. Environment Variables Management

- Load local secrets from `.env` in development/test using `dotenv` (`require "dotenv/load" if File.exist?(".env")`), never committing `.env` files to git.
- In production, read configuration directly from `ENV` (`ENV["DATABASE_URL"]`, `ENV["SESSION_SECRET"]`, API tokens).
- Keep reusable domain logic cleanly isolated inside plain `lib/<module>/` folders (no premature local gem packaging until a second project actually needs it).
