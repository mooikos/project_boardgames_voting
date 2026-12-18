# Testing Principles

Language-agnostic guidelines for keeping unit, integration, and browser UI tests fast, readable, and resilient to refactoring.

## 1. Sociable Domain Tests vs Boundary Mocks

- **Use real collaborators inside your domain**: Fast, deterministic, in-memory domain objects should be tested together rather than mocked out. Testing observable behavior instead of internal method calls lets you refactor internals without breaking tests.
- **Mock only external boundaries**: Reserve mocks, stubs, and fakes for slow, non-deterministic, or out-of-process dependencies (third-party HTTP APIs, email/SMS providers, payment gateways, or system clocks when exact timestamps matter).

## 2. Black-Box Browser UI Tests

- **Assert what the user sees**: End-to-end browser tests should verify visible UI output, navigation, and interactions through Page Objects — never internal application objects in memory.
- **Separate navigation, actions, and queries**: Prefer explicit multi-line steps (`page.visit`, then `page.action`, then `result = page.query`) over chaining navigation directly into assertions or queries.
- **Separate page objects, single-page specs, and multi-page flows**: Keep Page Objects in their own folder (`page_objects/`), mirror each rendered route 1-to-1 with a focused single-page spec (`pages/`), and place end-to-end multi-page journeys in a dedicated folder (`flows/`). That keeps single-page checks small and decoupled while still verifying critical cross-page transitions cleanly.
- **Treat Page Objects as living UI design documentation**: Name element accessors, actions, and queries in plain domain language describing the visible screen (`left_option_button`, `mark_unplayed_button`, `help_toggle`), organize each Page Object clearly into elements/actions/queries, and keep raw CSS/XPath selectors encapsulated inside the Page Object. Reading a Page Object should immediately explain what the screen offers and how a user interacts with it.

## 3. Test Readability & Isolation

- **One behavior per test case**: Avoid bundling unrelated expectations with `"and"` / `"or"` in a single test description.
- **Decouple endpoint and page tests**: Prepare initial state directly (via fixtures or injected test state) instead of exercising Endpoint A solely to set up Endpoint B.
- **Avoid magic literals**: Extract test identifiers and sample records into named variables or shared setup blocks, and match the test subject name 1-to-1 with the unit under test.
- **Separate fast feedback from slow suites**: Keep the default test command sub-second (unit + request tests) and run browser UI tests via a dedicated task.
