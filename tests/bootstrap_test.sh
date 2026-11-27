#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/bootstrap-test.XXXXXX")"
TARGET="${TEST_ROOT}/generated"

cleanup() {
  rm -rf "$TEST_ROOT"
}
trap cleanup EXIT

bash -n "$ROOT/bootstrap.sh"
find "$ROOT/templates" -type f -name '*.sh' -print0 |
  while IFS= read -r -d '' script; do bash -n "$script"; done

"$ROOT/bootstrap.sh" --dry-run example/generated "$TARGET" >/dev/null

"$ROOT/bootstrap.sh" --no-github --no-push example/generated "$TARGET"

cd "$TARGET"
test "$(git rev-parse --is-inside-work-tree)" = "true"
test "$(git config core.hooksPath)" = "githooks"
test -f .gitignore
test -f Makefile
test -f cmd/generated/main.go
grep -F 'module github.com/example/generated' go.mod >/dev/null
test -z "$(git remote)"

git diff --exit-code
git diff --cached --exit-code

make build >/dev/null
test -x dist/generated
go test ./...

printf 'bootstrap test passed\n'
