# Ruby Web Project Setup Guide

A reusable technical blueprint for lightweight, modular Ruby + Sinatra web applications with RSpec and pure Selenium WebDriver UI testing.

## 1. Runtime & Dependency Management

### Ruby Version Pinning (`asdf`)
Pin the exact Ruby version in `.tool-versions`:

```text
ruby 3.4.13
```

### `.gitignore`
Use concise, generic category comments:

```gitignore
# Backups
/backup/

# Bundler
/.bundle/
/vendor/bundle/

# Environment variables
.env
.env.*

# macOS
.DS_Store

# Logs
*.log
```

### `Gemfile`
Group dependencies by role with short category headers:

```ruby
# frozen_string_literal: true

source "https://rubygems.org"

# Web framework & server
gem "puma", "~> 8.1"
gem "rackup", "~> 2.2"
gem "sinatra", "~> 4.1"

# Development & test
group :development, :test do
  gem "dotenv", "~> 3.1"
  gem "rack-test", "~> 2.2"
  gem "rake", "~> 13.2"
  gem "rspec", "~> 3.13"

  # Browser UI testing
  gem "selenium-webdriver", "~> 4.27"

  # Static analysis & security
  gem "bundler-audit", "~> 0.9"
  gem "rubocop", "~> 1.75", require: false
  gem "rubocop-performance", "~> 1.25", require: false
  gem "rubocop-rake", "~> 0.7", require: false
  gem "rubocop-rspec", "~> 3.5", require: false

  # Debugging
  gem "debug", "~> 1.10"
end
```

## 2. Modular Sinatra & Rack Entry Point

- Subclass `Sinatra::Base` (modular style) rather than using classic top-level DSL so the app can be configured, subclassed, and isolated cleanly in tests.
- Always HTML-escape user-visible strings in ERB via a helper (`Rack::Utils.escape_html`).
- Provide a minimal `config.ru` so `bundle exec puma -p 9292` boots cleanly:

```ruby
# frozen_string_literal: true

# Application entry point
require_relative "app/web"

# Rack application
run MyApp::Web
```

## 3. RSpec & Rake Organization

### `.rspec` (Auto-Require Helper)
Auto-require `spec_helper` so individual spec files stay free of `require_relative` boilerplate:

```text
# Test helper
--require spec_helper

# Output format & colors
--format documentation
--color

# Execution order
--order random
```

### RSpec Conventions
- Prefer `RSpec.describe MyClass` with `described_class` and `subject(:instance)`.
- Mirror module/class namespaces in spec paths (`MyApp::Web` → `spec/my_app/web_spec.rb`) so `RSpec/SpecFilePathFormat` passes cleanly without overrides.
- Organize unit specs by method name (`describe ".new"`, `describe "#method_name"`).
- Share repeated app/fixture setup across specs via `RSpec.shared_context` in `spec/support/` and opt in explicitly with `include_context "..."`.
- Use RSpec `double(...)` with `allow` / `have_received` instead of hand-rolled anonymous fake objects.

### Consistent `Rakefile` Namespaces
Group test suites under `namespace :spec` and quality checks under `namespace :quality` so fast feedback stays the default while browser UI tests and linters remain one command away:

```ruby
# frozen_string_literal: true

require "rspec/core/rake_task"
require "rubocop/rake_task"

# Project test suites
namespace :spec do
  # Fast unit & request specs (excludes browser UI specs)
  RSpec::Core::RakeTask.new(:fast) do |t|
    t.pattern = "spec/**/*_spec.rb"
    t.exclude_pattern = "spec/ui/**/*_spec.rb"
  end

  # Browser UI specs (Selenium WebDriver + Chrome; set HEADLESS=0 to watch live)
  RSpec::Core::RakeTask.new(:ui) do |t|
    t.pattern = "spec/ui/**/*_spec.rb"
  end

  # Full project test suite
  RSpec::Core::RakeTask.new(:all) do |t|
    t.pattern = "spec/**/*_spec.rb"
  end
end

# Static analysis & security checks
namespace :quality do
  # Ruby linter (RuboCop + extensions)
  RuboCop::RakeTask.new(:lint)

  # Dependency CVE check (bundler-audit)
  desc "Check Gemfile.lock for known security advisories"
  task :audit do
    sh "bundle exec bundle-audit check --update"
  end

  # Run all quality checks
  desc "Run RuboCop and bundler-audit"
  task all: %i[lint audit]
end

task default: "spec:fast"
```

## 4. Static Analysis, Security & Debugging

- **RuboCop + extensions** (`rubocop`, `rubocop-performance`, `rubocop-rake`, `rubocop-rspec`, plus ORM-specific plugins such as `rubocop-sequel` when applicable): configured via `.rubocop.yml` using `plugins:` and `TargetRubyVersion: 3.4` (`RSpec/DescribeClass` excluded for `spec/ui/**/*` browser flow specs).
- **`bundler-audit`**: checks `Gemfile.lock` against the Ruby Advisory Database (`bundle exec rake quality:audit`).
- **Note on Brakeman**: Brakeman targets Ruby on Rails conventions and does not apply to plain Ruby / Sinatra apps; rely on RuboCop's built-in `Security/*` cops, `bundler-audit`, and Sinatra's `Rack::Protection`.
- **`debug` gem**: Ruby's official debugger (`binding.break` / `debugger`) included in `group :development, :test`.

## 5. Pure Selenium WebDriver + Lightweight Page Objects

For end-to-end browser verification without Capybara:

1. **Ephemeral Puma server helper (`spec/support/selenium_server.rb`)**:
   - Boots `Puma::Server.new(rack_app, nil, log_writer: Puma::LogWriter.null)` bound to `127.0.0.1` on port `0` (OS-assigned free port).
   - Launches Chrome via `Selenium::WebDriver.for(:chrome, options: options)` with `--headless=new` unless `ENV["HEADLESS"] == "0"`.
   - Always quits the WebDriver and stops Puma in an `ensure` block.
   - Keep `selenium_server.rb` required only inside `spec/ui/` specs so fast specs never pay Selenium's load time.

2. **One UI spec file per view (`spec/ui/<page>_spec.rb`)**:
   - Mirror view files 1-to-1 so UI specs stay small and easy to locate.

3. **Lightweight Page Objects (`spec/ui/pages/`)**:
   - `BasePage` holds `driver`, `base_url`, and `wait`, defines `#visit` using `self.class::PATH`, and provides shared helpers like `#current_url` and `#click_nav`.
   - Subclasses declare `PATH = "/..."` and expose clean domain actions/queries while hiding CSS selectors and Selenium waits.

### Commands Summary

```sh
bundle exec rake                    # Run fast unit & request specs
bundle exec rake spec:ui            # Run headless Chrome Selenium UI specs
HEADLESS=0 bundle exec rake spec:ui # Watch Chrome execute UI specs live
bundle exec rake spec:all           # Run all project specs
bundle exec rake quality:lint       # Run RuboCop
bundle exec rake quality:audit      # Run bundler-audit CVE check
bundle exec rake quality:all        # Run RuboCop + bundler-audit
bundle exec puma -p 9292            # Start local web server
```
