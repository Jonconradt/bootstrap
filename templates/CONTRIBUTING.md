# Contributing

Run `make config` once after cloning. Use `make lint test` for normal local
feedback and `make verify` before release.

If `make govulncheck` reports vulnerabilities, update Go using your package
manager, then run `bash scripts/dev/update-go-dependencies.sh`. The script uses
the installed Go release, raises the module's minimum Go version, updates
dependencies and `config.mk`, and reruns the scan. Review the resulting changes;
if a command fails, earlier changes remain in the working tree. Other scan
failures, such as network errors, may require separate investigation.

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
