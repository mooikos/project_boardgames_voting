# Iterative Development Workflow

A language-agnostic workflow for building software in small, transparent, test-driven steps where every change is easy to review and understand.

## 1. Micro-Step Cadence

- **1–3 small files per step**: Keep each change small enough to read in full in a single glance.
- **Explain the design idea & confirm before editing**: Share the rationale and each component's responsibility, list the exact files to create, modify, or delete, and wait for explicit approval before touching the working tree.
- **Prefer targeted diffs**: Edit existing files with focused patches rather than full-file rewrites so changes stay easy to inspect.
- **Verify, review diff, commit**: After each step, run the relevant automated checks, inspect the exact `git diff`, and create one focused commit on `main`.
- **Green commit history**: Every commit should leave the test suite passing and tell one clear part of the story via `git log -p`.

## 2. Outside-In TDD (Red → Green → Refactor)

- **Start from real user journeys**: Begin with the highest-level observable behavior (such as an HTTP endpoint or browser flow) rather than guessing low-level utilities upfront.
- **Let real needs pull in abstractions (YAGNI)**: Only introduce helper classes, value objects, or separate packages at the exact moment a real requirement calls for them — avoid speculative fields or premature packaging.
- **Red → Green → Refactor**:
  1. **Red**: Write focused failing tests describing the next concrete behavior.
  2. **Green**: Implement the simplest code that makes the tests pass.
  3. **Refactor**: Clean up duplication or extract cohesive modules once behavior is protected by passing tests.

## 3. Living Project Documentation

Keep three lightweight project documents updated continuously so work can pause and resume cleanly at any time:
- **`AGENTS.md`**: Working agreements, coding/testing rules, architecture boundaries, common commands, and current progress snapshot.
- **`docs/project-decisions.md`**: Living specification recording product goals, technical/architecture decisions, and the phased roadmap.
- **`docs/setup-history.md`**: Exact bootstrap commands to recreate the local environment from scratch.
- **`docs/playbook/`**: Strictly project-agnostic guides updated whenever a reusable workflow habit or tooling choice is adopted.

## 4. Configuration & Incremental Cleanup

- **Comment configuration files cleanly**: Add concise, generic category headers above entries in config/setup files without hardcoding project-specific prose where generic labels are clearer.
- **Incremental cleanup**: When rebuilding or refactoring from an archived backup folder, remove each archived file as soon as its replacement is committed and verified (and track a temporary reminder until the archive is gone).
