# Application Server & Web Stack

Lightweight Ruby web stack choices designed for fast iteration with zero JavaScript build tooling.

## 1. Web Framework: Modular Sinatra

- Subclass `Sinatra::Base` (modular style) rather than using classic top-level DSL so the app can be configured, subclassed, and isolated cleanly in tests.
- Keep Sinatra routes thin: parse HTTP params at the boundary and delegate domain logic to plain Ruby classes in `lib/`.
- Disable Sinatra's debug exception page (`set :show_exceptions, false`) and define explicit `not_found` (404) and `error` (500) handlers so unhandled failures log internally without ever leaking stack traces or `ENV` secrets to browsers.
- Rely on Sinatra's built-in `Rack::Protection` and signed `HttpOnly` (`same_site: :lax`) session cookies when sessions are enabled.

## 2. Views & Frontend (Zero Node Build Pipeline)

- **Server-rendered ERB templates** under `app/views/` with a shared `layout.erb`.
- **Always escape dynamic HTML output** via a helper (`Rack::Utils.escape_html`).
- **Bespoke CSS + minimal vanilla JS** served directly from `public/` (no Node, npm, or bundler pipeline).

## 3. Rack Entry Point & Puma

- Provide a minimal `config.ru` requiring the application entry point and calling `run MyApp::Web` so Rack servers (such as Puma) boot with zero extra ceremony.
- Choose **Puma** (latest patched major line verified clean by `bundler-audit`) as a battle-tested, thread-safe Rack server that also embeds cleanly in browser test harnesses via `Puma::Server`.
- Expose a lightweight `GET /up` health-check endpoint (returning `200 ok`, verifying database connectivity once persistence is attached) so container orchestrators and cloud hosts can probe readiness reliably.
