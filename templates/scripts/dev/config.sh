#!/usr/bin/env bash
set -Eeuo pipefail

case "$(uname -s)" in
  Darwin)
    for tool in git go gh shellcheck; do
      if ! command -v "$tool" >/dev/null 2>&1; then
        command -v brew >/dev/null 2>&1 || {
          printf 'Homebrew is required on macOS: https://brew.sh\n' >&2
          exit 1
        }
        brew install "$tool"
      fi
    done
    ;;
  Linux)
    packages=()
    for tool in git go gh shellcheck; do
      if ! command -v "$tool" >/dev/null 2>&1; then
        case "$tool" in
          go) packages+=(golang-go) ;;
          *) packages+=("$tool") ;;
        esac
      fi
    done
    if ((${#packages[@]})); then
      command -v apt-get >/dev/null 2>&1 || {
        printf 'Only Debian/Ubuntu Linux is supported by make config\n' >&2
        exit 1
      }
      command -v sudo >/dev/null 2>&1 || {
        printf 'sudo is required to install Linux system packages\n' >&2
        exit 1
      }
      sudo -A apt-get update
      sudo -A apt-get install -y "${packages[@]}"
    fi
    ;;
  *)
    printf 'Unsupported operating system: %s\n' "$(uname -s)" >&2
    exit 1
    ;;
esac

command -v git >/dev/null 2>&1 || { printf 'git is required\n' >&2; exit 1; }
command -v go >/dev/null 2>&1 || { printf 'Go is required\n' >&2; exit 1; }

git config core.hooksPath githooks
chmod +x githooks/* 2>/dev/null || true

printf 'Go: '
go version
printf 'Git: '
git --version
printf 'GitHub CLI: '
gh --version | head -n 1
printf 'Repository hooks configured at githooks/\n'
