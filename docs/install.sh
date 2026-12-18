#!/usr/bin/env bash

set -Eeuo pipefail

bootstrap_revision="29f76fa69787ec9f6387a955105faefac05fae39"

if ! { exec 3</dev/tty; } 2>/dev/null; then
  printf 'An interactive terminal is required to enter the repository name.\n' >&2
  exit 1
fi

owner=""
if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
  owner="$(gh api user --jq '.login' 2>/dev/null || true)"
fi
if [[ -z "$owner" ]]; then
  owner="$(git config --get github.user 2>/dev/null || true)"
fi

repository_input=""
if [[ -n "$owner" ]]; then
  read -r -u 3 -p "Repository name (OWNER/NAME, default owner ${owner}): " repository_input
else
  read -r -u 3 -p "Repository name (OWNER/NAME): " repository_input
fi

if [[ -z "$repository_input" ]]; then
  printf 'Repository name is required.\n' >&2
  exit 1
fi

case "$repository_input" in
  */*)
    repository_slug="$repository_input"
    ;;
  *)
    [[ -n "$owner" ]] || {
      printf 'Enter the repository as OWNER/NAME.\n' >&2
      exit 1
    }
    repository_slug="${owner}/${repository_input}"
    ;;
esac

if [[ ! "$repository_slug" =~ ^[^/[:space:]]+/[^/[:space:]]+$ ]]; then
  printf 'Repository must use OWNER/NAME form and include a repository name.\n' >&2
  exit 1
fi

original_directory="$PWD"
repository_name="${repository_slug#*/}"
[[ -n "${HOME:-}" ]] || {
  printf 'HOME is not set.\n' >&2
  exit 1
}
bootstrap_directory="$(cd "$HOME" 2>/dev/null && pwd -P)/.bootstrap"
bootstrap_link="${original_directory}/bootstrap.sh"
target_directory="${original_directory}/${repository_name}"

print_bootstrap_recovery() {
  printf 'To recover safely, inspect and back up %s, move it aside, and remove any bootstrap.sh links pointing into it before rerunning this installer.\n' "$bootstrap_directory" >&2
}

case "$repository_name" in
  *[!A-Za-z0-9._-]*|"."|"..")
    printf 'Invalid repository name: %s\n' "$repository_name" >&2
    exit 1
    ;;
esac

if [[ "$target_directory" == "$bootstrap_link" ]]; then
  printf 'Repository name is reserved for the bootstrap link: %s\n' "$repository_name" >&2
  exit 1
fi

if [[ -e "$target_directory" || -L "$target_directory" ]]; then
  printf 'Cannot create repository: directory already exists: %s\n' "$target_directory" >&2
  printf 'Choose a different repository name or remove/move that directory.\n' >&2
  exit 1
fi

if [[ -e "$bootstrap_link" || -L "$bootstrap_link" ]]; then
  if [[ ! -L "$bootstrap_link" || ! "$bootstrap_link" -ef "$bootstrap_directory/bootstrap.sh" ]]; then
    printf 'Cannot create bootstrap link: path already exists and does not point to %s\n' "$bootstrap_directory/bootstrap.sh" >&2
    exit 1
  fi
fi

if [[ -e "$bootstrap_directory" || -L "$bootstrap_directory" ]]; then
  root="$(git -C "$bootstrap_directory" rev-parse --show-toplevel 2>/dev/null)" || {
    printf 'Existing bootstrap path is not a Git repository: %s\n' "$bootstrap_directory" >&2
    print_bootstrap_recovery
    exit 1
  }
  remote="$(git -C "$bootstrap_directory" config --get remote.origin.url)" || {
    printf 'Existing bootstrap repository has no origin URL: %s\n' "$bootstrap_directory" >&2
    print_bootstrap_recovery
    exit 1
  }
  if [[ "$root" != "$(cd "$bootstrap_directory" && pwd -P)" ]] ||
    [[ ! "$remote" =~ ^(https://github\.com/|ssh://git@github\.com/|git@github\.com:)Jonconradt/bootstrap(\.git)?/?$ ]] ||
    [[ ! -x "$bootstrap_directory/bootstrap.sh" || ! -d "$bootstrap_directory/templates" ]]; then
    printf 'Existing bootstrap path is not a usable Jonconradt/bootstrap checkout: %s\n' "$bootstrap_directory" >&2
    print_bootstrap_recovery
    exit 1
  fi
  checkout_status="$(git -C "$bootstrap_directory" status --porcelain --untracked-files=all --ignored --ignore-submodules=none)" || {
    printf 'Cannot verify bootstrap checkout: %s\n' "$bootstrap_directory" >&2
    print_bootstrap_recovery
    exit 1
  }
  if [[ -n "$checkout_status" ]]; then
    printf 'Bootstrap checkout has local changes or extra files: %s\n' "$bootstrap_directory" >&2
    print_bootstrap_recovery
    exit 1
  fi
  head_revision="$(git -C "$bootstrap_directory" rev-parse --verify 'HEAD^{commit}' 2>/dev/null)" || head_revision=""
  if [[ "$head_revision" == "$bootstrap_revision" ]]; then
    checkout_action="Reusing"
  else
    git -C "$bootstrap_directory" fetch origin "$bootstrap_revision" || {
      printf 'Cannot fetch pinned bootstrap commit %s.\n' "$bootstrap_revision" >&2
      print_bootstrap_recovery
      exit 1
    }
    if ! git -C "$bootstrap_directory" merge --ff-only FETCH_HEAD; then
      printf 'Existing bootstrap checkout cannot be fast-forwarded to pinned commit %s.\n' "$bootstrap_revision" >&2
      print_bootstrap_recovery
      exit 1
    fi
    checkout_action="Updated"
  fi
else
  git init -q "$bootstrap_directory"
  git -C "$bootstrap_directory" remote add origin https://github.com/Jonconradt/bootstrap.git
  git -C "$bootstrap_directory" fetch --depth 1 origin "$bootstrap_revision"
  git -C "$bootstrap_directory" checkout -q --detach FETCH_HEAD
  checkout_action="Installed"
fi

head_revision="$(git -C "$bootstrap_directory" rev-parse --verify 'HEAD^{commit}' 2>/dev/null)" || head_revision=""
checkout_status="$(git -C "$bootstrap_directory" status --porcelain --untracked-files=all --ignored --ignore-submodules=none)" || {
  printf 'Cannot verify bootstrap checkout: %s\n' "$bootstrap_directory" >&2
  exit 1
}
if [[ "$head_revision" != "$bootstrap_revision" || -n "$checkout_status" ]]; then
  printf 'Bootstrap checkout must be clean and at pinned commit %s: %s\n' "$bootstrap_revision" "$bootstrap_directory" >&2
  print_bootstrap_recovery
  exit 1
fi
printf '==> %s bootstrap repository: %s\n' "$checkout_action" "$bootstrap_directory"

if [[ ! -L "$bootstrap_link" ]]; then
  ln -s "$bootstrap_directory/bootstrap.sh" "$bootstrap_link"
  printf '==> Created link: %s\n' "$bootstrap_link"
fi

"$bootstrap_link" "$repository_slug" "$target_directory"
