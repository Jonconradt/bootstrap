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

"$ROOT/bootstrap.sh" --no-github --dry-run example/generated "$TARGET" >/dev/null
ln -s "$ROOT" "$TEST_ROOT/bootstrap"
ln -s bootstrap/bootstrap.sh "$TEST_ROOT/bootstrap.sh"
"$TEST_ROOT/bootstrap.sh" --no-github --dry-run example/generated "$TARGET" >/dev/null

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

SOURCE="$TEST_ROOT/source"
mkdir "$SOURCE"
cp "$ROOT/bootstrap.sh" "$SOURCE/"
cp -R "$ROOT/templates" "$SOURCE/"
git -C "$SOURCE" init -q
git -C "$SOURCE" add --all
git -C "$SOURCE" -c user.name=Test -c user.email=test@example.invalid commit -qm fixture
source_commit="$(git -C "$SOURCE" rev-parse HEAD)"
"$SOURCE/bootstrap.sh" --no-github example/clean "$TEST_ROOT/clean"
grep -Fx "commit=$source_commit" "$TEST_ROOT/clean/.bootstrap-version" >/dev/null
grep -Fx 'state=clean' "$TEST_ROOT/clean/.bootstrap-version" >/dev/null
git -C "$TEST_ROOT/clean" show HEAD:.bootstrap-version | grep -Fx "commit=$source_commit" >/dev/null
printf 'local change\n' > "$SOURCE/templates/local-change"
"$SOURCE/bootstrap.sh" --no-github example/dirty "$TEST_ROOT/dirty"
grep -Fx "commit=$source_commit" "$TEST_ROOT/dirty/.bootstrap-version" >/dev/null
grep -Fx 'state=dirty' "$TEST_ROOT/dirty/.bootstrap-version" >/dev/null
test -f "$TEST_ROOT/dirty/local-change"
rm -rf "$SOURCE/.git"
"$SOURCE/bootstrap.sh" --no-github example/unknown "$TEST_ROOT/unknown"
grep -Fx 'commit=unknown' "$TEST_ROOT/unknown/.bootstrap-version" >/dev/null
grep -Fx 'state=unknown' "$TEST_ROOT/unknown/.bootstrap-version" >/dev/null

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
test -f scripts/eid-injector/main.go
test -f scripts/eid-injector/main_test.go
grep -F 'module github.com/example/generated' go.mod >/dev/null
grep -F 'make verify' .github/workflows/ci.yml >/dev/null
grep -F 'lint-changed' Makefile >/dev/null
test -z "$(git remote)"

make --no-print-directory lint

output="$(bash scripts/dev/run-quiet.sh quiet-test sh -c 'printf "failure detail\n"; exit 7' 2>&1)" && {
  printf 'run-quiet unexpectedly succeeded\n' >&2
  exit 1
} || status=$?
test "${status:-0}" -eq 7
grep -F 'quiet-test ... FAILED (exit 7)' <<<"$output" >/dev/null
grep -F 'failure detail' <<<"$output" >/dev/null
output="$(VERBOSE=1 bash scripts/dev/run-quiet.sh verbose-test sh -c 'printf "verbose detail\n"' 2>&1)"
grep -F 'verbose detail' <<<"$output" >/dev/null

cat > cmd/generated/eid_hook_fixture_test.go <<'EOF'
package main

import (
	"log/slog"
	"testing"
)

func logForEIDHook() {
	slog.Info("hook fixture")
}

func TestLogForEIDHook(t *testing.T) {
	t.Helper()
	logForEIDHook()
}
EOF
git add cmd/generated/eid_hook_fixture_test.go
git commit -m "test: exercise EID pre-commit hook" >/dev/null
grep -E '"EID", "[A-Za-z0-9]{8}"' cmd/generated/eid_hook_fixture_test.go >/dev/null

git diff --exit-code
git diff --cached --exit-code

mkdir -p "$TEST_ROOT/mock-bin" "$TEST_ROOT/mock-home"
cat > "$TEST_ROOT/mock-bin/go" <<'EOF'
#!/usr/bin/env bash
printf 'mock govulncheck output\n'
exit "${MOCK_GO_STATUS:-0}"
EOF
chmod +x "$TEST_ROOT/mock-bin/go"
for verbose in 0 1; do
  if output="$(HOME="$TEST_ROOT/mock-home" PATH="$TEST_ROOT/mock-bin:$PATH" \
    MOCK_GO_STATUS=3 make --no-print-directory govulncheck V="$verbose" 2>&1)"; then
    printf 'govulncheck failure was not propagated\n' >&2
    exit 1
  fi
  grep -F 'mock govulncheck output' <<<"$output" >/dev/null
  grep -F 'How to fix govulncheck failures:' <<<"$output" >/dev/null
  grep -F 'bash scripts/dev/update-go-dependencies.sh' <<<"$output" >/dev/null
done
output="$(HOME="$TEST_ROOT/mock-home" PATH="$TEST_ROOT/mock-bin:$PATH" \
  make --no-print-directory govulncheck 2>&1)"
if grep -F 'How to fix govulncheck failures:' <<<"$output" >/dev/null; then
  printf 'govulncheck printed failure guidance on success\n' >&2
  exit 1
fi

mkdir -p "$TEST_ROOT/update-check/scripts/dev"
cp go.mod config.mk security.mk "$TEST_ROOT/update-check/"
cp scripts/dev/update-go-dependencies.sh scripts/dev/run-quiet.sh "$TEST_ROOT/update-check/scripts/dev/"
printf 'include config.mk\ninclude security.mk\n' > "$TEST_ROOT/update-check/Makefile"
real_go="$(command -v go)"
cat > "$TEST_ROOT/mock-bin/go" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$GO_CALLS"
case "$*" in
  version) printf 'go version go%s linux/amd64\n' "${MOCK_GO_VERSION:-1.24.8}" ;;
  'mod edit '*) exec "$REAL_GO" "$@" ;;
  'get -u ./...') exit "${MOCK_GET_STATUS:-0}" ;;
  'mod tidy') ;;
  'run '*) printf 'mock govulncheck output\n'; exit "${MOCK_SCAN_STATUS:-0}" ;;
  *) printf 'Unexpected go command: %s\n' "$*" >&2; exit 1 ;;
esac
EOF
export REAL_GO="$real_go" GO_CALLS="$TEST_ROOT/go-calls"
(
  cd "$TEST_ROOT/update-check"
  export HOME="$TEST_ROOT/mock-home" PATH="$TEST_ROOT/mock-bin:$PATH"
  output="$(bash scripts/dev/update-go-dependencies.sh 2>&1)"
  grep -Fx 'go 1.24.8' go.mod >/dev/null
  grep -Fx 'toolchain go1.24.8' go.mod >/dev/null
  grep -Fx 'GO_VERSION := 1.24.8' config.mk >/dev/null
  grep -Fx 'get -u ./...' "$GO_CALLS" >/dev/null
  grep -Fx 'mod tidy' "$GO_CALLS" >/dev/null
  grep -F 'run golang.org/x/vuln/cmd/govulncheck@' "$GO_CALLS" >/dev/null
  grep -F 'govulncheck passed with Go 1.24.8.' <<<"$output" >/dev/null

  if output="$(MOCK_GO_VERSION=1.23.9 bash scripts/dev/update-go-dependencies.sh 2>&1)"; then
    printf 'Go version older than the module minimum was accepted\n' >&2
    exit 1
  fi
  grep -F 'older than the module minimum' <<<"$output" >/dev/null
  grep -Fx 'go 1.24.8' go.mod >/dev/null
  grep -Fx 'GO_VERSION := 1.24.8' config.mk >/dev/null

  if output="$(MOCK_GET_STATUS=1 bash scripts/dev/update-go-dependencies.sh 2>&1)"; then
    printf 'Failed dependency update was accepted\n' >&2
    exit 1
  fi
  grep -F 'Update failed' <<<"$output" >/dev/null
  if grep -F 'govulncheck passed' <<<"$output" >/dev/null; then
    printf 'Failed dependency update reported success\n' >&2
    exit 1
  fi

  if output="$(MOCK_SCAN_STATUS=3 bash scripts/dev/update-go-dependencies.sh 2>&1)"; then
    printf 'Failed vulnerability scan was accepted\n' >&2
    exit 1
  fi
  grep -F 'mock govulncheck output' <<<"$output" >/dev/null
  grep -F 'Update failed' <<<"$output" >/dev/null
  if grep -F 'govulncheck passed' <<<"$output" >/dev/null; then
    printf 'Failed vulnerability scan reported success\n' >&2
    exit 1
  fi
)

make build >/dev/null
test -x dist/generated
go test ./...

printf 'bootstrap test passed\n'
