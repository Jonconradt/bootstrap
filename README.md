# Go Repository Bootstrap

This repository provides a macOS/Linux shell bootstrap for creating a new Go
GitHub repository. It uses templates, then initializes an independent Git
repository whose remotes and commits cannot affect this bootstrap repository.

## Prerequisites

- Bash 4 or later
- Git
- Go
- GitHub CLI (`gh`) with `gh auth login` unless `--no-github` is used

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

The installer reuses an existing `~/.bootstrap` checkout if its origin is the
canonical GitHub HTTPS or SSH URL for this repository and its templates and
executable script are present. It does not update the checkout. A correct
existing link is reused; conflicting files, links, or target directories cause
an error rather than being overwritten. If an older checkout does not support
running through the link, update it manually before using the installer.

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

Owners must follow GitHub's naming rules: at most 39 letters, digits, or
single hyphens, beginning and ending with a letter or digit. Repository names
may contain letters, digits, dots, underscores, and hyphens (except `.` and
`..`); the name is also used for the command directory and binary. The branch
must be a valid Git branch name.

`--dry-run` requires an explicit `OWNER/REPOSITORY`, does not check GitHub
authentication or install Go, and prints the planned operations without
creating files. Git is still required to validate the branch.

If creation fails after the target is made, the script removes the target.
Parent directories created for the target are retained. If GitHub creation or
push fails, check GitHub for a repository that may have been created and remove
it manually if needed.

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

The weekly Tool pin freshness workflow checks the generated template's
`config.mk` tool versions. Run it locally with
`bash templates/scripts/dev/check-tool-pins.sh templates/config.mk`; see the
template's `CONTRIBUTING.md` for prerequisites and update guidance.
