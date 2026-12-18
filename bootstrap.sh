#!/usr/bin/env bash

set -Eeuo pipefail

script_path="${BASH_SOURCE[0]}"
while [[ -L "$script_path" ]]; do
  script_dir="$(cd "$(dirname "$script_path")" && pwd)"
  script_path="$(readlink "$script_path")"
  [[ "$script_path" = /* ]] || script_path="${script_dir}/${script_path}"
done
SCRIPT_DIR="$(cd "$(dirname "$script_path")" && pwd)"
TEMPLATE_DIR="${SCRIPT_DIR}/templates"

usage() {
  cat <<'EOF'
Usage: bootstrap.sh [options] OWNER/REPOSITORY [DIRECTORY]
       bootstrap.sh [options] REPOSITORY [DIRECTORY]

Create a new Go repository with local quality gates and GitHub automation.

Options:
  --public               Create a public GitHub repository
  --private              Create a private GitHub repository (default)
  --branch NAME          Initial branch name (default: main)
  --go-version VERSION   Go toolchain version (default: from go.mod)
  --no-github            Create only a local repository
  --no-push              Initialize and commit locally, but do not push
  --dry-run              Print actions without changing files (requires OWNER/REPOSITORY)
  --help                 Show this help

DIRECTORY defaults to ./REPOSITORY.
EOF
}

die() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

log() {
  printf '==> %s\n' "$*"
}

run() {
  if [[ "${DRY_RUN}" == "1" ]]; then
    printf 'dry-run:'
    printf ' %q' "$@"
    printf '\n'
  else
    "$@"
  fi
}

visibility="private"
branch="main"
go_version=""
github="1"
push="1"
dry_run="0"
DRY_RUN="0"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --public) visibility="public"; shift ;;
    --private) visibility="private"; shift ;;
    --branch)
      [[ $# -ge 2 ]] || die "--branch requires a value"
      branch="$2"
      shift 2
      ;;
    --go-version)
      [[ $# -ge 2 ]] || die "--go-version requires a value"
      go_version="$2"
      shift 2
      ;;
    --no-github) github="0"; push="0"; shift ;;
    --no-push) push="0"; shift ;;
    --dry-run) dry_run="1"; shift ;;
    --help|-h) usage; exit 0 ;;
    --*) die "unknown option: $1" ;;
    *)
      if [[ -z "${repository_arg:-}" ]]; then
        repository_arg="$1"
      elif [[ -z "${target_arg:-}" ]]; then
        target_arg="$1"
      else
        die "unexpected argument: $1"
      fi
      shift
      ;;
  esac
done

DRY_RUN="$dry_run"

[[ -n "${repository_arg:-}" ]] || { usage >&2; exit 2; }

if [[ "$repository_arg" == */* ]]; then
  [[ "$repository_arg" =~ ^[^/[:space:]]+/[^/[:space:]]+$ ]] ||
    die "repository must use OWNER/NAME form"
  owner="${repository_arg%%/*}"
  repo="${repository_arg#*/}"
else
  [[ "$dry_run" == "0" ]] ||
    die "--dry-run requires OWNER/REPOSITORY; the owner is not looked up"
  if [[ "$repository_arg" =~ [^A-Za-z0-9._-] ]] ||
    [[ "$repository_arg" == "." || "$repository_arg" == ".." ]]; then
    die "repository name must contain only letters, numbers, dots, underscores, or hyphens"
  fi
  if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
    owner="$(gh api user --jq '.login' 2>/dev/null || true)"
  fi
  [[ -n "${owner:-}" ]] ||
    die "repository argument must use OWNER/NAME form unless you are authenticated with gh"
  repo="$repository_arg"
fi
target="${target_arg:-${PWD}/${repo}}"
[[ "$target" = /* ]] || target="${PWD}/${target}"
target="$(cd "$(dirname "$target")" 2>/dev/null && printf '%s/%s' "$(pwd)" "$(basename "$target")" || printf '%s' "$target")"

case "$repo" in
  *[!A-Za-z0-9._-]*|"."|"..") die "invalid repository name: $repo" ;;
esac

[[ ${#owner} -le 39 && "$owner" =~ ^[A-Za-z0-9](-?[A-Za-z0-9])*$ ]] ||
  die "invalid GitHub owner: $owner"
[[ -z "$go_version" || "$go_version" =~ ^[0-9]+(\.[0-9]+)*((rc|beta)[0-9]+)?$ ]] ||
  die "invalid Go version: $go_version"

command -v git >/dev/null 2>&1 || die "git is required"
[[ "$branch" != -* ]] && git check-ref-format "refs/heads/$branch" >/dev/null 2>&1 &&
  [[ "$branch" != "HEAD" ]] || die "invalid branch name: $branch"

[[ -d "$TEMPLATE_DIR" ]] || die "template directory not found: $TEMPLATE_DIR"
[[ ! -e "$target" && ! -L "$target" ]] || die "target already exists: $target"

if [[ "$dry_run" == "1" ]]; then
  log "Preparing repository $owner/$repo"
  log "Check for Go and install it if missing; check GitHub authentication if needed"
  run mkdir -p "$target"
  run cp -R "${TEMPLATE_DIR}/." "$target/"
  run git -C "$target" init --initial-branch="$branch"
  run git -C "$target" config core.hooksPath githooks
  log "Configure Git identity if needed"
  [[ -z "$go_version" ]] || log "Set Go toolchain version to $go_version"
  log "Set module to github.com/$owner/$repo and configure repository name"
  log "Create cmd/$repo/main.go and internal/doc.go; make development scripts executable"
  run git -C "$target" add --all
  run git -C "$target" commit -m "chore: bootstrap repository"
  if [[ "$github" == "1" ]]; then
    run gh repo create "$owner/$repo" "--${visibility}" --source "$target" --remote origin
    if [[ "$push" == "1" ]]; then
      run git -C "$target" push -u origin "$branch"
    fi
  fi
  log "Dry run complete"
  exit 0
fi

if ! command -v go >/dev/null 2>&1; then
  case "$(uname -s)" in
    Darwin)
      command -v brew >/dev/null 2>&1 || die "Go is required; install Go or Homebrew"
      log "Installing Go with Homebrew"
      run brew install go
      ;;
    Linux)
      command -v apt-get >/dev/null 2>&1 || die "Go is required and this Linux distribution is unsupported"
      command -v sudo >/dev/null 2>&1 || die "sudo is required to install Go"
      log "Installing Go with apt"
      run sudo -A apt-get update
      run sudo -A apt-get install -y golang-go
      ;;
    *)
      die "unsupported operating system: $(uname -s)"
      ;;
  esac
fi
command -v go >/dev/null 2>&1 || die "Go is still not available on PATH"

if [[ "$github" == "1" ]]; then
  command -v gh >/dev/null 2>&1 || die "GitHub CLI (gh) is required, or use --no-github"
  gh auth status >/dev/null 2>&1 || die "run 'gh auth login' before creating a GitHub repository"
fi

log "Preparing repository $owner/$repo"
mkdir -p "$(dirname "$target")"
mkdir "$target" || die "could not create target: $target"
remote_attempted="0"
cleanup() {
  local status=$?
  if [[ "$status" != "0" ]]; then
    rm -rf -- "$target" || printf 'error: could not remove target: %s\n' "$target" >&2
    if [[ "$remote_attempted" == "1" ]]; then
      printf 'error: check GitHub for a repository that may have been created: %s/%s\n' "$owner" "$repo" >&2
    fi
  fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

copy_template() {
  local source="$1"
  local destination="$2"
  if [[ -d "$source" ]]; then
    run mkdir -p "$destination"
    if [[ "$DRY_RUN" == "1" ]]; then
      run cp -R "$source/." "$destination/"
    else
      cp -R "$source/." "$destination/"
    fi
  else
    run mkdir -p "$(dirname "$destination")"
    if [[ "$DRY_RUN" == "1" ]]; then
      run cp "$source" "$destination"
    else
      cp "$source" "$destination"
    fi
  fi
}

DRY_RUN="$dry_run"
copy_template "${TEMPLATE_DIR}/." "$target/"

if [[ "$dry_run" == "1" ]]; then
  log "Dry run complete"
  exit 0
fi

cd "$target"
run git init --initial-branch="$branch"
run git config core.hooksPath githooks

escape_sed_replacement() {
  local value="$1"
  value="${value//\\/\\\\}"
  value="${value//&/\\&}"
  value="${value//|/\\|}"
  printf '%s' "$value"
}

owner_replacement="$(escape_sed_replacement "$owner")"
repo_replacement="$(escape_sed_replacement "$repo")"
year="$(date +%Y)"
for file in README.md FEATURES.md LICENSE SECURITY.md; do
  sed -i.bak \
    -e "s|{{REPOSITORY_OWNER}}|${owner_replacement}|g" \
    -e "s|{{REPOSITORY_NAME}}|${repo_replacement}|g" \
    -e "s|{{YEAR}}|${year}|g" "$file"
  rm -f "${file}.bak"
done

if [[ -z "$(git config user.name || true)" ]]; then
  git config user.name "${GIT_AUTHOR_NAME:-Repository Bootstrap}"
fi
if [[ -z "$(git config user.email || true)" ]]; then
  git config user.email "${GIT_AUTHOR_EMAIL:-bootstrap@example.invalid}"
fi

if [[ -n "$go_version" ]]; then
  sed -i.bak "s/^toolchain go[0-9][0-9.]*/toolchain go${go_version}/" go.mod
  rm -f go.mod.bak
fi

sed -i.bak "s|^module .*|module github.com/${owner}/${repo}|" go.mod
rm -f go.mod.bak
sed -i.bak "s|repository|${repo}|g" config.mk build.mk 2>/dev/null || true
rm -f config.mk.bak build.mk.bak

mkdir -p cmd/"$repo" internal
cat > "cmd/$repo/main.go" <<'EOF'
// Package main implements the generated Go executable.
package main

import "fmt"

func main() {
	fmt.Println("Repository bootstrapped successfully")
}
EOF

cat > internal/doc.go <<'EOF'
// Package internal contains private implementation shared by commands in this repository.
package internal
EOF

run chmod +x scripts/dev/*.sh 2>/dev/null || true
run git add --all

if ! git diff --cached --quiet; then
  run git -c user.name="${GIT_AUTHOR_NAME:-Repository Bootstrap}" \
    -c user.email="${GIT_AUTHOR_EMAIL:-bootstrap@example.invalid}" \
    commit -m "chore: bootstrap repository"
fi

if [[ "$github" == "1" ]]; then
  log "Creating $visibility GitHub repository"
  remote_attempted="1"
  gh repo create "$owner/$repo" "--${visibility}" --source "$target" --remote origin
  if [[ "$push" == "1" ]]; then
    run git push -u origin "$branch"
  fi
elif [[ "$push" == "1" ]]; then
  log "Skipping push because GitHub creation was disabled"
fi

log "Repository ready: $target"
printf 'Next: cd %q && make config\n' "$target"

# v0.0.0
