# Engineering Playbook

A portable, project-agnostic collection of development methodology habits and technical setup guides. Copy this folder as-is into new projects.

## Contents

### Language-Agnostic Methodology (`methodology/`)
- [Workflow](methodology/workflow.md) — micro-step cadence, rationale-first confirmation, outside-in TDD, YAGNI, living project documentation (`AGENTS.md`, `project-decisions.md`, `setup-history.md`), and incremental cleanup.
- [Testing Principles](methodology/testing-principles.md) — sociable domain tests vs external-boundary mocks, black-box UI tests, decoupled test setup, and readability habits.

### Ruby Stack & Setup (`ruby/`)
- [Coding Style](ruby/coding-style.md) — modern shorthand syntax, explicit branching, pure helpers, plain English naming, and fail-loud domain errors.
- [Environment & Runtime](ruby/environment-and-runtime.md) — Ruby version pinning (`asdf`), `.gitignore`, Bundler `Gemfile` grouping, and environment variables (`dotenv`).
- [Application Server & Web Stack](ruby/application-server.md) — modular Sinatra, server-rendered ERB + bespoke CSS + minimal vanilla JS (zero Node build pipeline), Rack `config.ru`, Puma, and `GET /up` health checks.
- [Database & Persistence](ruby/database.md) — Sequel + thin repositories, database-agnostic schemas, YAGNI columns & query-driven indexing, local Docker setup, and uniform test DB cleanup.
- [Testing & Tasks](ruby/testing-and-tasks.md) — RSpec organization, Rake namespaces (`spec:*`, `quality:*`), and pure Selenium WebDriver + lightweight Page Objects.
- [Static Analysis & Debugging](ruby/static-analysis-and-debug.md) — RuboCop + extensions, `bundler-audit`, why Brakeman is Rails-only, and the `debug` gem.
