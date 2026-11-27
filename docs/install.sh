#!/usr/bin/env bash

set -Eeuo pipefail

owner=""
if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
  owner="$(gh api user --jq '.login' 2>/dev/null || true)"
fi
if [[ -z "$owner" ]]; then
  owner="$(git config --get github.user 2>/dev/null || true)"
fi

repository_input=""
if [[ -n "$owner" ]]; then
  read -r -e -i "${owner}/" -p "Repository name (OWNER/NAME): " repository_input
else
  read -r -p "Repository name (OWNER/NAME): " repository_input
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
target_directory="${original_directory}/${repository_name}"

if [[ -e "$target_directory" ]]; then
  printf 'Cannot create repository: directory already exists: %s\n' "$target_directory" >&2
  printf 'Choose a different repository name or remove/move that directory.\n' >&2
  exit 1
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

git clone --depth 1 https://github.com/Jonconradt/bootstrap.git "$tmp/bootstrap"
cd "$tmp/bootstrap"
./bootstrap.sh "$repository_slug" "$target_directory"
