# Generated Go Repository

This repository was created by the Go repository bootstrap.

## Setup

```sh
make config
make lint test
```

## Quality gates

```sh
make config
make lint
make test
make security
make verify
make pre-push
make build
make install
make release
```

`make verify` runs the complete verification gate, including race tests,
changed-package coverage, and fuzz tests.

Pull requests and pushes to `main` run the fast `make verify-ci` gate: Go
formatting, vet and tests, shell lint, required-document checks, and JSON lint.
CI uses setup-go and the runner's shellcheck; it does not run `make config`.
The full `make verify` gate runs nightly at 03:00 UTC and on manual dispatch.
The CI, Verify, and Release workflows cache Go modules and build artifacts using
`go.mod`, `go.sum` when present, `config.mk` (which pins Go-based tool
versions), and the workflow file. Separate keys let full verification save its
additional tools. Verify and Release also cache uv downloads for Python lint.

Markdown and HTML lint are opt-in via `make lint-multilang`,
`make lint-markdown`, or `make lint-html`; they use npm downloads and are not
part of the default `make lint` or `make verify` gates.

## Repository guidance

- [AGENTS.md](AGENTS.md) contains the short agent-facing workflow.
- [FEATURES.md](FEATURES.md) maps user-visible behavior.
- [CONTRIBUTING.md](CONTRIBUTING.md) defines the regression and review policy.
- [ARCHITECTURE.md](ARCHITECTURE.md) defines the package layout.

Language lint targets run when matching source files exist:

```text
make lint-multilang
```

Release rollback:

```text
make release-rollback BAD_VERSION=vMAJOR.MINOR.PATCH GOOD_VERSION=vMAJOR.MINOR.PATCH
```
