# Contributing

Run `make config` once after cloning. Use `make lint test` for normal local
feedback and `make verify` before release.

The pre-commit hook injects EIDs and runs gofmt on staged non-vendor Go files,
then stages those updates. It rejects the commit if any of those files has
unstaged changes; stage or temporarily remove those changes before retrying.
Other unstaged files are left alone. Lint runs in the pre-push checks, not
pre-commit.

If `make govulncheck` reports vulnerabilities, update Go using your package
manager, then run `bash scripts/dev/update-go-dependencies.sh`. The script uses
the installed Go release, raises the module's minimum Go version, updates
dependencies and `config.mk`, and reruns the scan. Review the resulting changes;
if a command fails, earlier changes remain in the working tree. Other scan
failures, such as network errors, may require separate investigation.

The weekly Tool pin freshness workflow checks the tool versions in `config.mk`
against their latest stable releases. Run `bash scripts/dev/check-tool-pins.sh`
to check locally (requires `gh`, `curl`, and `jq`; authenticate `gh` to avoid
GitHub API rate limits). Review and update mismatched pins manually; lookup
failures also fail the check. Go toolchain updates are handled separately.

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
