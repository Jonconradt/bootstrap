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

## Repository guidance

- [AGENTS.md](AGENTS.md) contains the short agent-facing workflow.
- [FEATURES.md](FEATURES.md) maps user-visible behavior.
- [CONTRIBUTING.md](CONTRIBUTING.md) defines the regression and review policy.
- [ARCHITECTURE.md](ARCHITECTURE.md) defines the package layout.

Language lint targets run when matching source files exist:

```text
make lint-multilang
```

## Releases

Before the first release, create the `stable` environment in GitHub repository
settings and configure any required reviewers or deployment protection rules.
Release from a clean checkout of the default branch after pushing HEAD to origin:

```sh
make release VERSION=v1.2.3
git push origin v1.2.3
```

The workflow requires an annotated tag at the checked-out commit and verifies
the binary's embedded version, source revision and checksum before publishing.
The generated command must support `-version`, print only the version followed
by a newline, and exit successfully. Release builds set `main.version` to the
exact tag via `make build VERSION=v1.2.3`; ordinary builds default to `dev`.
If replacing the sample command or build, preserve this contract or packaging
will fail. The checksum manifest is relative to the downloaded binary; verify
both files in the same directory with `sha256sum --check SHA256SUMS`.
It currently publishes a Linux runner binary only. Provenance attestations are
not generated; OIDC permissions are deliberately omitted until attestation is
implemented. Checksums provide integrity, not build provenance.

Release rollback:

```text
make release-rollback BAD_VERSION=vMAJOR.MINOR.PATCH GOOD_VERSION=vMAJOR.MINOR.PATCH
```
