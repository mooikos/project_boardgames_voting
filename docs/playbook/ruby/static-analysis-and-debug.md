# Static Analysis, Security & Debugging

Rationale behind linting, dependency vulnerability scanning, and debugging choices in Ruby projects.

## 1. Linting: RuboCop + Extensions

- **Use RuboCop's `plugins:` mechanism** alongside focused ecosystem extensions:
  - `rubocop-performance`: catches subtle Ruby allocation and performance antipatterns early.
  - `rubocop-rake`: keeps `Rakefile` task definitions clean and consistent.
  - `rubocop-rspec`: enforces consistent, readable RSpec structure and namespace-aligned file paths.
  - ORM-specific plugins (such as `rubocop-sequel`): add only when that ORM is in use.
- **Target the project's pinned Ruby version** and enable `NewCops` so modern Ruby idioms are checked automatically.
- **Exclude generated/archived folders** (such as `vendor/` or temporary `backup/` archives) so linting stays focused on active source code.
- **Keep RuboCop's idiomatic defaults intact** (such as guard clauses, short `if`/`unless` modifiers, and clean conditional assignments), and add a concise one-line rationale comment above every configured rule (separated cleanly from section headers):
  - `Style/Documentation` disabled when concise, self-explanatory class/method naming is preferred over mandatory boilerplate class comments.
  - `Style/StringLiterals` set consistently (double quotes) to avoid churn when adding string interpolation.
  - `Layout/MultilineMethodCallIndentation` set to `indented` so chained method calls align cleanly regardless of receiver length.
  - `RSpec/DescribeClass` excluded for browser UI flow specs (`spec/ui/**/*`) because they verify multi-step user journeys rather than a single Ruby class.
  - Keep `RSpec/ExampleLength` and `RSpec/MultipleExpectations` moderately bounded so tests stay focused without forcing artificial splits on multi-step request/UI assertions.
  - Keep `RSpec/VerifiedDoubles` enabled (`instance_double`) so external boundary doubles stay checked against real method signatures, and configure `RSpec/MessageSpies` (`EnforcedStyle: receive`) with `RSpec/StubbedMock` disabled when preferring single-step `expect(...).to receive(...).and_return(...)` over duplicating setup across `allow` and `have_received`.

## 2. Security & Dependency Auditing

- **`bundler-audit`**: Scans `Gemfile.lock` against the Ruby Advisory Database so vulnerable gem versions are caught immediately (run via a Rake task alongside linting).
- **Why skip Brakeman on Sinatra**: Brakeman is designed around Ruby on Rails conventions (`app/controllers`, ActiveRecord, Rails routes) and does not meaningfully analyze plain Ruby / Sinatra apps. For Sinatra, combine RuboCop's built-in `Security/*` cops, `bundler-audit`, and Sinatra's `Rack::Protection`.

## 3. Debugging

- Include Ruby's official **`debug`** gem in development/test groups so breakpoints (`binding.break` / `debugger`) work interactively without external debugger setup.
