# Go Repository Bootstrap

This repository provides a macOS/Linux shell bootstrap for creating a new Go
GitHub repository. It uses templates, then initializes an independent Git
repository whose remotes and commits cannot affect this bootstrap repository.

## Prerequisites

- Bash 4 or later
- Git
- Go
- GitHub CLI (`gh`) with `gh auth login` unless `--no-github` is used

## Use

```sh
git clone <this-repository-url>
cd bootstrap
./bootstrap.sh OWNER/REPOSITORY
```

The target directory defaults to `./REPOSITORY`. Common alternatives:

```sh
./bootstrap.sh --public OWNER/REPOSITORY /tmp/REPOSITORY
./bootstrap.sh --no-github OWNER/REPOSITORY
./bootstrap.sh --dry-run OWNER/REPOSITORY
```

## Isolation

The generated repository is initialized locally under the selected target.
The script does not reuse or modify the bootstrap repository's Git state,
working tree, branches, commits, or remotes. GitHub creation and push operations
apply only to the generated repository.

## Generated interface

```text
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
