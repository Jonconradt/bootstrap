# Agent instructions

This repository is a Go project whose verification gate is the source of truth.

Before reporting work complete:

- Run `make verify`.
- Add a regression test, property test, lint rule, or type constraint whenever
  you correct a bug.
- Use existing Make targets and scripts instead of inventing one-off commands.
- Keep package boundaries explicit and SQL access behind private internal
  packages.
- Update [FEATURES.md](FEATURES.md) when user-facing behavior changes.

Do not add fallback behavior that makes a failed lint, test, security, or build
check appear to pass. Preserve visible failures and visible skips.

Consider property-based testing or a state-machine model when the project gains
genuinely complex parsing, scheduling, authentication, or concurrent state
transitions. It should be added only for a concrete invariant that unit tests
cannot cover reliably.

Run `make smoke` only if this repository later provides such a target; the
generated template does not require Docker.
