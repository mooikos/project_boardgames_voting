# Ruby Coding Style & Readability

## 1. Baseline

- Follow the community **[Ruby Style Guide](https://rubystyle.guide/)** enforced automatically via **RuboCop** (see [Static Analysis & Debugging](static-analysis-and-debug.md)).
- Keep RuboCop defaults intact unless a specific override is discussed and documented in `.rubocop.yml`.

## 2. Additional Readability Preferences

- **Modern shorthand syntax**: Prefer Ruby 3.1+ shorthand keyword/hash syntax (`Item.new(matchup:, outcome:)`) over repeating `matchup: matchup`.
- **Prefer explicit `if / else / end` over ternary `? :`**: Avoid ternary operators in most cases so branching reads clearly top-to-bottom.
- **Avoid lambdas (`-> { ... }` / `lambda`)**: Prefer explicit named methods (`def` or `method(:name)`) for clarity and to avoid subtle framework traps (for example, Sinatra's `set :key, -> { ... }` re-executes the lambda on every access instead of memoizing).
- **Avoid multi-value array returns**: Return a single clear value or an immutable `Data.define` object instead of packing unrelated values into `[first, second]` arrays.
- **Avoid mutating passed-in arguments**: Return fresh hashes or arrays from helper methods rather than mutating collections handed in by the caller.
- **Plain, everyday English names**: Prefer clear, non-abbreviated identifiers (`results`, `first_element_id`, `first_element_index`) over terse abbreviations or sophisticated jargon.
- **Fail loudly with custom domain errors**: Define a module error hierarchy (`class Error < StandardError; end` plus specific subclasses) and raise on invalid or unknown inputs rather than silently coercing or returning `false`.
- **Translate untrusted input at boundaries**: Parse/coerce external string inputs (HTTP params, env vars) at the web/CLI boundary so domain classes stay strictly typed.
