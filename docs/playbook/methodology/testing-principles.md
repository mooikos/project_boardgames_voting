# Testing Principles

Language-agnostic guidelines for keeping unit, integration, and browser UI tests fast, readable, and resilient to refactoring.

## 1. Sociable Domain Tests vs Boundary Mocks

- **Use real collaborators inside your domain**: Fast, deterministic, in-memory domain objects should be tested together rather than mocked out. Testing observable behavior instead of internal method calls lets you refactor internals without breaking tests.
- **Mock only external boundaries**: Reserve mocks, stubs, and fakes for slow, non-deterministic, or out-of-process dependencies (third-party HTTP APIs, email/SMS providers, payment gateways, or system clocks when exact timestamps matter).

## 2. Black-Box Browser UI Tests

- **Assert what the user sees**: End-to-end browser tests should verify visible UI output, navigation, and interactions through Page Objects — never internal application objects in memory.
- **Separate navigation, actions, and queries**: Prefer explicit multi-line steps (`page.visit`, then `page.action`, then `result = page.query`) over chaining navigation directly into assertions or queries.
- **Mirror views 1-to-1**: Keep one focused UI test file per page/view so tests stay small and easy to locate.

## 3. Test Readability & Isolation

- **One behavior per test case**: Avoid bundling unrelated expectations with `"and"` / `"or"` in a single test description.
- **Decouple endpoint and page tests**: Prepare initial state directly (via fixtures or injected test state) instead of exercising Endpoint A solely to set up Endpoint B.
- **Avoid magic literals**: Extract test identifiers and sample records into named variables or shared setup blocks, and match the test subject name 1-to-1 with the unit under test.
- **Separate fast feedback from slow suites**: Keep the default test command sub-second (unit + request tests) and run browser UI tests via a dedicated task.
