# Go Repository Bootstrap

This repository provides a macOS/Linux shell bootstrap for creating a new Go
GitHub repository. It uses templates, then initializes an independent Git
repository whose remotes and commits cannot affect this bootstrap repository.

## Prerequisites

- Bash 4 or later
- Git
- curl and `shasum` (for the installer)
- Go
- GitHub CLI (`gh`) with `gh auth login` unless `--no-github` is used

## Quick start

```sh
(
  tmp="$(mktemp -d)" || exit 1
  trap 'rm -rf "$tmp"' EXIT
  curl -fsSL https://b00tstr4p.com/install.sh -o "$tmp/install.sh" &&
    printf '%s  %s\n' 'f2b5799dea3eb96172a6723e304b2e06427c96ab3468e07de4f1097b82274d86' "$tmp/install.sh" | shasum -a 256 -c &&
    bash "$tmp/install.sh"
)
```

Enter `<owner>/<repository>` at the prompt. The installer reads from the
terminal; an interactive terminal is required. It checks out a pinned commit
of the bootstrap repository into `~/.bootstrap` and
creates a private GitHub repository by default:

```text
~
└── .bootstrap/         # persistent template checkout

~/code/
├── bootstrap.sh         # link to ~/.bootstrap/bootstrap.sh
└── <repository>/        # independent generated repository
```

If `gh auth login` has established a GitHub user, enter just the repository
name and the authenticated user is used as the owner.

Run the link from the desired parent directory to create more repositories:

```sh
cd ~/code
./bootstrap.sh <owner>/<repository2>
```

The installer reuses an existing `~/.bootstrap` checkout only if its origin is
the canonical GitHub HTTPS or SSH URL, its HEAD matches the pinned commit, and
its working tree has no tracked changes or untracked or ignored files. It does
not update the checkout. A correct existing link is reused; conflicting paths
cause an error rather than being overwritten. Move or remove an incompatible
checkout before reinstalling, after preserving any changes you need.

The SHA-256 is also published at
[`install.sh.sha256`](https://b00tstr4p.com/install.sh.sha256). Compare the
expected digest with a trusted copy of this README before downloading: a
checksum obtained only from the same compromised site cannot authenticate the
script. When changing `docs/install.sh`, update the checksum file and both
quick-start commands (`shasum -a 256 docs/install.sh`).

## Direct use

You can also clone this repository manually and run its script. The target
directory defaults to `./REPOSITORY` relative to the current working directory,
not the script's location. Common alternatives:

```sh
~/.bootstrap/bootstrap.sh --public OWNER/REPOSITORY /tmp/REPOSITORY
~/.bootstrap/bootstrap.sh --no-github --no-push REPOSITORY
~/code/bootstrap.sh --no-github OWNER/REPOSITORY
~/code/bootstrap.sh --dry-run OWNER/REPOSITORY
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
