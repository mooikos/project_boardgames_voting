# Ruby Testing & Rake Tasks

Standard setup for RSpec, Rake task namespaces, and pure Selenium WebDriver browser UI testing.

## 1. RSpec Configuration (`.rspec`)

- Auto-require `spec_helper` (`--require spec_helper`) so individual spec files stay free of repetitive `require_relative` boilerplate.
- Enable readable documentation output with color (`--format documentation`, `--color`) and randomized test execution (`--order random`) to catch hidden order dependencies between specs early.

### RSpec Conventions
- Prefer `RSpec.describe MyClass` with `described_class` and `subject(:my_class)` matching the class name 1-to-1 so tests stay resilient to class renames and immediately self-explanatory.
- Mirror module/class namespaces in unit spec paths (`MyApp::Domain::Service` → `spec/my_app/domain/service_spec.rb`) so `RSpec/SpecFilePathFormat` passes cleanly without overrides.
- Split HTTP endpoint specs 1-to-1 by route or feature area under a dedicated web subfolder (e.g., `spec/my_app/web/health_spec.rb`, `spec/my_app/web/..._spec.rb`), mirroring browser UI specs (`spec/ui/`) so endpoint suites stay small and focused (excluding that subfolder from `RSpec/SpecFilePathFormat` in `.rubocop.yml`).
- Organize unit specs by method name (`describe ".new"`, `describe "#method_name"`) so output reads like an executable API specification.
- Share repeated app/fixture setup across specs via `RSpec.shared_context` in `spec/support/` and opt in explicitly with `include_context "..."` to avoid hidden global magic while eliminating duplication.
- Use RSpec verified doubles (`instance_double(...)`) with single-step `expect(...).to receive(...).and_return(...)` for external boundaries rather than hand-rolled anonymous fake objects or duplicated `allow` + `have_received` setup.
- Block external network calls globally in `spec/spec_helper.rb` with `WebMock.disable_net_connect!(allow_localhost: true)` so no spec can accidentally hit live third-party services while local browser/server traffic continues working, and test HTTP clients directly against real `Net::HTTP` via WebMock stubs.
- Inject a lightweight `sleeper:` callable (defaulting to `Kernel.method(:sleep)`) for retry/backoff tests so suites run instantaneously (note that clock-freezing libraries like Timecop freeze `Time.now` rather than intercepting `Kernel#sleep`).

## 2. Consistent `Rakefile` Namespaces

Organize Rake tasks under explicit namespaces rather than mixing top-level tasks with namespaced ones:
- **`namespace :spec`**:
  - `spec:fast` (default task): runs unit and request specs while excluding slow browser UI specs, keeping the TDD loop sub-second.
  - `spec:ui`: runs real-browser Selenium UI specs on demand.
  - `spec:all`: runs the full suite before releases or major milestones.
- **`namespace :quality`**:
  - `quality:lint`: runs RuboCop.
  - `quality:audit`: runs `bundler-audit` to check dependencies for known CVEs.
  - `quality:all`: runs all static/security checks together.

## 3. Pure Selenium WebDriver + Lightweight Page Objects

Choosing **pure `selenium-webdriver` without Capybara** keeps the browser test stack minimal, transparent, and free of DSL magic:

1. **Ephemeral Puma server helper (`spec/support/selenium_server.rb`)**:
   - Boots an in-process `Puma::Server` with a null log writer bound to loopback (`127.0.0.1`) on port `0` so the OS assigns an unused port — preventing port conflicts without hardcoding test ports.
   - Launches Chrome headless by default (with an opt-out env flag like `HEADLESS=0` for visual debugging) and relies on Selenium Manager to resolve `chromedriver` automatically.
   - Always quits the WebDriver and stops Puma in an `ensure` block so failed specs never leak orphan browser processes, and configures `Selenium::WebDriver::Wait` to ignore both `NoSuchElementError` and `StaleElementReferenceError` so page navigations never flake mid-wait.
   - Require this helper only inside `spec/ui/` specs so fast specs never pay Selenium's boot overhead.
2. **At least one UI spec per page and one per main user flow (`spec/ui/<area>_spec.rb`)**:
   - Mirror views/areas cleanly, assert visible browser behavior only (black-box), and always add or update Selenium UI specs whenever introducing a new page or user flow.
3. **Lightweight Page Objects (`spec/ui/pages/`)**:
   - `BasePage` holds the driver, base URL, and explicit wait helper, defines `#visit` once via `self.class::PATH` (avoiding duplicated `visit` methods in subclasses), and provides shared navigation helpers.
   - Subclasses declare `PATH` and expose domain-level actions/queries while isolating CSS selectors and Selenium waits in one place.
