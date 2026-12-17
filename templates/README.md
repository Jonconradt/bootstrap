# {{REPOSITORY_NAME}}

This repository was created for **{{REPOSITORY_OWNER}}/{{REPOSITORY_NAME}}** in
{{YEAR}} by the Go repository bootstrap.

## Post-bootstrap checklist

- [ ] Replace the placeholder executable with the intended application behavior.
- [ ] Update `FEATURES.md` and `ARCHITECTURE.md` to match the implementation.
- [ ] Review repository configuration and GitHub settings before the first release.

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
