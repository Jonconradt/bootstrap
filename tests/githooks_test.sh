#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/bootstrap-githooks-test.XXXXXX")"
trap 'rm -rf "$TEST_ROOT"' EXIT

cd "$TEST_ROOT"
git init -q
git config user.name "Hook Test"
git config user.email "hook-test@example.invalid"
mkdir -p githooks scripts/eid-injector
cp "$ROOT/templates/githooks/pre-commit" githooks/
cp "$ROOT/templates/scripts/eid-injector/main.go" scripts/eid-injector/
cp "$ROOT/templates/go.mod" .
cat > a.go <<'EOF'
package example

import "log/slog"

func logMessage() { slog.Info("initial") }
EOF
cat > 'z file.go' <<'EOF'
package example

const staged = "initial"
EOF
printf 'initial\n' > note.txt
git add .
git commit -qm initial
git config core.hooksPath githooks

sed -i.bak 's/"initial"/"staged"/' a.go 'z file.go'
rm -f -- a.go.bak 'z file.go.bak'
printf 'staged\n' > note.txt
git add -- a.go 'z file.go' note.txt
printf '\nconst unstaged = "not for commit"\n' >> 'z file.go'
printf 'unstaged\n' >> note.txt
cp 'z file.go' "$TEST_ROOT/working-copy"
git diff --binary > "$TEST_ROOT/unstaged.patch"
git diff --cached --binary > "$TEST_ROOT/staged.patch"
head_before="$(git rev-parse HEAD)"

if output="$(git commit -m partial 2>&1)"; then
  printf 'partially staged Go file was accepted\n' >&2
  exit 1
fi
grep -F 'staged Go file has unstaged changes: z file.go' <<<"$output" >/dev/null
test "$(git rev-parse HEAD)" = "$head_before"
git diff --binary > "$TEST_ROOT/unstaged-after.patch"
git diff --cached --binary > "$TEST_ROOT/staged-after.patch"
cmp "$TEST_ROOT/unstaged.patch" "$TEST_ROOT/unstaged-after.patch"
cmp "$TEST_ROOT/staged.patch" "$TEST_ROOT/staged-after.patch"

git checkout-index -f -- 'z file.go'
git commit -qm 'commit staged changes'
grep -E '"EID", "[A-Za-z0-9]{8}"' a.go >/dev/null
git show HEAD:a.go | grep -E '"EID", "[A-Za-z0-9]{8}"' >/dev/null
git show 'HEAD:z file.go' | grep -F 'const staged = "staged"' >/dev/null
if git show 'HEAD:z file.go' | grep -F 'not for commit' >/dev/null; then
  printf 'unstaged Go change entered the commit\n' >&2
  exit 1
fi
test "$(git show HEAD:note.txt)" = staged
test "$(cat note.txt)" = $'staged\nunstaged'
cp "$TEST_ROOT/working-copy" 'z file.go'
git diff -- 'z file.go' | grep -F 'not for commit' >/dev/null

printf 'githooks test passed\n'
