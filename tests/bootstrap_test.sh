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
ln -s "$ROOT" "$TEST_ROOT/bootstrap"
ln -s bootstrap/bootstrap.sh "$TEST_ROOT/bootstrap.sh"
"$TEST_ROOT/bootstrap.sh" --dry-run example/generated "$TARGET" >/dev/null

mkdir "$TEST_ROOT/bin"
cat > "$TEST_ROOT/bin/gh" <<'EOF'
#!/usr/bin/env bash
if [[ "$1 $2" == "auth status" ]]; then
  exit 0
fi
if [[ "$1 $2" == "api user" ]]; then
  printf 'example\n'
  exit 0
fi
exit 1
EOF
chmod +x "$TEST_ROOT/bin/gh"
OWNERLESS_TARGET="${TEST_ROOT}/generated-ownerless"
(
  cd "$TEST_ROOT"
  test "$(git rev-parse --is-inside-work-tree 2>/dev/null || true)" = ""
  PATH="$TEST_ROOT/bin:$PATH" "$ROOT/bootstrap.sh" --no-github --no-push generated "$OWNERLESS_TARGET"
)
grep -F 'module github.com/example/generated' "$OWNERLESS_TARGET/go.mod" >/dev/null

"$TEST_ROOT/bootstrap.sh" --no-github --no-push example/generated "$TARGET"

cd "$TARGET"
test "$(git rev-parse --is-inside-work-tree)" = "true"
test "$(git config core.hooksPath)" = "githooks"
test -f .gitignore
test -f Makefile
test -f cmd/generated/main.go
test -f .golangci.yml
test -f AGENTS.md
test -f FEATURES.md
test -f .github/pull_request_template.md
grep -F 'module github.com/example/generated' go.mod >/dev/null
grep -F 'make verify' .github/workflows/ci.yml >/dev/null
grep -F 'lint-changed' Makefile >/dev/null
test -z "$(git remote)"

git diff --exit-code
git diff --cached --exit-code

make build >/dev/null
test -x dist/generated
go test ./...

printf 'bootstrap test passed\n'
