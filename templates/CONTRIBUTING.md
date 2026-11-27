# Contributing

Run `make config` once after cloning. Use `make lint test` for normal local
feedback and `make verify` before release.

## Required changes

- Add regression tests for runtime behavior.
- Add malformed-input and failure-path tests.
- Keep unit tests deterministic and independent of external services.
- Update architecture and user documentation for behavioral changes.
- When a bug exposes a reusable invariant, prefer a lint rule, property test,
  type change, or state-machine model over another prose-only rule.

## Exceptions

Document specification exceptions in this file with the requirement, rationale,
owner, and review date. Security, source-integrity, and publication controls
cannot be weakened.
