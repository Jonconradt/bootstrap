#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/bootstrap-release-test.XXXXXX")"
trap 'rm -rf "$TEST_ROOT"' EXIT
unset GITHUB_SHA

expect_failure() {
  local expected="$1" output
  shift
  if output="$("$@" 2>&1)"; then
    printf 'unexpected success: %s\n' "$*" >&2
    exit 1
  fi
  if ! grep -F "$expected" <<<"$output" >/dev/null; then
    printf 'expected %s, got:\n%s\n' "$expected" "$output" >&2
    exit 1
  fi
}

"$ROOT/bootstrap.sh" --no-github example/release-test "$TEST_ROOT/project" >/dev/null
git init --bare --initial-branch=main "$TEST_ROOT/origin.git" >/dev/null
cd "$TEST_ROOT/project"
git config core.hooksPath /dev/null
git remote add origin "$TEST_ROOT/origin.git"
git push -u origin main >/dev/null
mkdir "$TEST_ROOT/bin"
cat > "$TEST_ROOT/bin/make" <<'EOF'
#!/usr/bin/env bash
if [[ "${DIRTY_DURING_CHECK:-}" ]]; then
  touch dirty-during-check
fi
EOF
chmod +x "$TEST_ROOT/bin/make"

touch dirty-file
expect_failure 'clean worktree' env PATH="$TEST_ROOT/bin:$PATH" bash scripts/release/release.sh v1.0.0
rm dirty-file
expect_failure 'clean worktree' env DIRTY_DURING_CHECK=1 PATH="$TEST_ROOT/bin:$PATH" bash scripts/release/release.sh v1.0.0
rm dirty-during-check

git -c core.hooksPath=/dev/null commit --allow-empty -m 'unpushed' >/dev/null
expect_failure 'HEAD to be pushed' env PATH="$TEST_ROOT/bin:$PATH" bash scripts/release/release.sh v1.0.0
git push origin main >/dev/null
git checkout -b feature >/dev/null
expect_failure 'default branch' env PATH="$TEST_ROOT/bin:$PATH" bash scripts/release/release.sh v1.0.0
git checkout main >/dev/null
git checkout --detach >/dev/null
expect_failure 'detached HEAD' env PATH="$TEST_ROOT/bin:$PATH" bash scripts/release/release.sh v1.0.0
git checkout main >/dev/null

git tag -a v1.0.0 -m remote
git push origin refs/tags/v1.0.0 >/dev/null
git tag -d v1.0.0 >/dev/null
expect_failure 'already exists on origin' env PATH="$TEST_ROOT/bin:$PATH" bash scripts/release/release.sh v1.0.0
git push origin :refs/tags/v1.0.0 >/dev/null
env PATH="$TEST_ROOT/bin:$PATH" bash scripts/release/release.sh v1.0.0
test "$(git cat-file -t refs/tags/v1.0.0)" = tag
expect_failure 'already exists' env PATH="$TEST_ROOT/bin:$PATH" bash scripts/release/release.sh v1.0.0

git tag v1.0.1
expect_failure 'annotated tag at HEAD' bash scripts/release/package.sh v1.0.1
git tag -a v1.0.2 -m old HEAD^
expect_failure 'annotated tag at HEAD' bash scripts/release/package.sh v1.0.2
expect_failure 'invalid release version' bash scripts/release/package.sh bad
expect_failure 'does not match GITHUB_SHA' env GITHUB_SHA="$(git rev-parse HEAD^)" bash scripts/release/package.sh v1.0.0
touch dirty-file
expect_failure 'clean worktree' bash scripts/release/package.sh v1.0.0
rm dirty-file
GITHUB_SHA="$(git rev-parse HEAD)" bash scripts/release/package.sh v1.0.0
test "$(dist/release-test -version)" = v1.0.0
bash scripts/release/checksum.sh
mkdir "$TEST_ROOT/download"
cp dist/release-test dist/SHA256SUMS "$TEST_ROOT/download/"
(
  cd "$TEST_ROOT/download"
  if command -v sha256sum >/dev/null 2>&1; then
    checksum=(sha256sum)
  else
    checksum=(shasum -a 256)
  fi
  test "$(awk '{print $2}' SHA256SUMS)" = release-test
  "${checksum[@]}" --check SHA256SUMS
  printf 'tampered\n' >> release-test
  expect_failure 'FAILED' "${checksum[@]}" --check SHA256SUMS
)

cat > "$TEST_ROOT/bin/make" <<'EOF'
#!/usr/bin/env bash
if [[ "$*" == *release-binary* ]]; then
  printf 'dist/release-test\n'
fi
EOF
go build -o dist/release-test ./cmd/release-test
expect_failure 'binary version does not match' env PATH="$TEST_ROOT/bin:$PATH" bash scripts/release/package.sh v1.0.0
go build -buildvcs=false -ldflags '-X main.version=v1.0.0' -o dist/release-test ./cmd/release-test
expect_failure 'incorrect source metadata' env PATH="$TEST_ROOT/bin:$PATH" bash scripts/release/package.sh v1.0.0

printf 'release test passed\n'
