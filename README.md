# Go Repository Bootstrap

This repository provides a macOS/Linux shell bootstrap for creating a new Go
GitHub repository. It uses templates, then initializes an independent Git
repository whose remotes and commits cannot affect this bootstrap repository.

## Prerequisites

- Bash 4 or later
- Git
- Go
- GitHub CLI (`gh`) with `gh auth login` unless `--no-github` is used

macOS includes Bash 3.2. Install a newer Bash with Homebrew and put it first
on `PATH` before running the installer or generated links:

```sh
brew install bash
export PATH="$(brew --prefix)/bin:$PATH"
bash --version
```

## Quick start

```sh
curl -fsSL https://b00tstr4p.com/install.sh | bash
```

Enter `<owner>/<repository>` at the prompt. The installer reads from the
terminal even though the script is piped from curl; an interactive terminal is
required. It clones the bootstrap repository into `~/.bootstrap` and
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
cause an error rather than being overwritten. If the checkout is incompatible
with the installer, preserve any needed changes, remove or move
`~/.bootstrap`, and rerun the verified Quick start command to install the
pinned checkout.

## Update, uninstall, and troubleshooting

- To refresh the installer checkout, preserve any needed changes, remove or
  move `~/.bootstrap`, and rerun the verified Quick start command. The
  installer installs a pinned revision and does not update existing checkouts.
  Existing generated repositories are not updated.
- To uninstall, remove the `bootstrap.sh` links you created and then remove
  `~/.bootstrap`. Generated repositories and GitHub repositories are separate
  and are not removed.
- If an existing checkout, link, or target causes an error, inspect the path
  and move or remove it only if it is no longer needed. For GitHub operations,
  install `gh` and run `gh auth login`; use `--no-github` for local-only use.
- On Debian/Ubuntu, `make config` can complete without `gh` if the package is
  unavailable. Install GitHub CLI separately if you need GitHub operations.

The original `specification.md` is not included in this repository; the README
and templates describe the available interface.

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

`make lint` uses golangci-lint's standard checks, including vet and
staticcheck. The standalone `make vet` and `make staticcheck` targets remain
available. Contextcheck and gocritic are not enabled by default; errcheck is
part of the standard set.
