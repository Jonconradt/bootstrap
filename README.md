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
    printf '%s  %s\n' 'f66ff648cf9470c6b4d61565d2d8adde78a9b2c7c8008ffa7bd89d2bf079a85d' "$tmp/install.sh" | shasum -a 256 -c &&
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
reuse an exact match; a clean, valid older checkout is advanced to the pinned
commit with a fast-forward only. A correct existing link is reused; conflicting
paths cause an error rather than being overwritten. To recover from a rejected
checkout, inspect and back up any work in `~/.bootstrap`, move that directory
aside, remove any `bootstrap.sh` symlinks pointing to it, and rerun the latest
verified installer. Do not delete the old checkout until you have preserved
any changes you need.

To update the installed checkout, use the latest checksum-verified installer.
For a clean, valid older checkout, it fetches the new pinned commit and advances
with `git merge --ff-only`; unrelated history is never reset or overwritten.
This is the same fast-forward-only update policy as `git pull --ff-only`. If
the checkout has local changes or cannot be fast-forwarded, preserve your work
and use the recovery steps above.

When preparing a new installer release, first wait for the other planned
changes to merge, then set `bootstrap_revision` in `docs/install.sh` to the
resulting `main` commit SHA. Recompute `docs/install.sh.sha256`, update the
embedded SHA-256 in this README and `docs/index.html`, and run
`tests/install_test.sh`. Merge the installer change last so its pin targets
the final `main` containing the preceding changes.

The SHA-256 is also published at
[`install.sh.sha256`](https://b00tstr4p.com/install.sh.sha256). Compare the
expected digest with a trusted copy of this README before downloading: a
checksum obtained only from the same compromised site cannot authenticate the
script.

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
