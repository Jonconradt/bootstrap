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
coverage, fuzz tests, and benchmarks. Coverage requires 80% of application
statements outside `cmd/` and `scripts/`, excluding entry points and developer
tools; it is skipped until there are application statements to measure.
Fuzzing and benchmarks are skipped when no targets exist.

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
