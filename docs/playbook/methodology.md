# Iterative Development Methodology

A reusable workflow for building software in small, transparent, test-driven steps where every change is easy to review and understand.

## 1. Micro-Step Cadence

- **1–3 small files per step**: Keep each change small enough to read in full in a single glance.
- **Confirm before editing**: State the exact files to create, modify, or delete and wait for explicit approval before touching the working tree.
- **Verify, review diff, commit**: After each step, run the relevant automated tests, inspect the exact `git diff`, and create one focused commit on `main`.
- **Clean commit history**: Every commit should leave the test suite green and tell one clear part of the story via `git log -p`.

## 2. Outside-In TDD (Red → Green → Refactor)

- **Start from real user journeys**: Begin with the highest-level behavior (e.g. an HTTP endpoint or browser flow) rather than guessing low-level utilities upfront.
- **Let real needs pull in abstractions (YAGNI)**: Only introduce value objects, helpers, or extracted libraries at the exact moment a real requirement calls for them — avoid speculative fields or premature abstractions.
- **Red → Green → Refactor**:
  1. **Red**: Write focused failing specs describing the next concrete behavior.
  2. **Green**: Implement the simplest code that makes the specs pass.
  3. **Refactor**: Clean up duplication or extract cohesive modules once behavior is verified by green tests.

## 3. Testing Habits

- **One behavior per `it` clause**: Avoid bundling unrelated assertions with `"and"` / `"or"` in a single example description.
- **Decouple endpoint and page tests**: Prepare initial state directly (e.g. via injected test state or fixtures) instead of exercising Endpoint A just to set up Endpoint B.
- **Avoid magic literals**: Extract test identifiers and sample records into named `let` variables or a shared context.
- **Separate fast feedback from slow browser checks**: Keep the default test command sub-second (unit + request specs) and run real browser UI specs via a dedicated task.
- **Keep navigation, actions, and queries separate**: In UI specs, prefer explicit multi-line steps (`page.visit`, then `page.action`, then `result = page.query`) over chaining commands and queries together.

## 4. Code Readability & Explicitness

- **Prefer explicit `if / else / end` over ternary `? :`**: Avoid ternary operators in most cases so branching reads clearly top-to-bottom.
- **Avoid multi-value array returns**: Return a single clear value or a named value object (`Data.define`) instead of packing unrelated values into `[first, second]` arrays.
- **Fail loudly on invalid inputs**: Raise explicit custom domain errors rather than silently coercing inputs or returning `false`.

## 5. Configuration, Documentation & Cleanup

- **Comment configuration files cleanly**: Add concise, generic category headers above entries in config/setup files (`.gitignore`, `Gemfile`, `.rspec`, `Rakefile`, `config.ru`, etc.) without hardcoding project-specific prose where generic labels are clearer.
- **Living documentation**: Record architecture/product decisions in a living spec and keep reusable technical playbooks updated whenever a new tool or pattern is adopted.
- **Incremental cleanup**: When refactoring or rebuilding from an archived backup folder, prune each archived file once its replacement is committed and verified.
