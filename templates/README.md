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

Language lint targets run when matching source files exist:

```text
make lint-multilang
```

Release rollback:

```text
make release-rollback BAD_VERSION=vMAJOR.MINOR.PATCH GOOD_VERSION=vMAJOR.MINOR.PATCH
```
