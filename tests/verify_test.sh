#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/bootstrap-verify-test.XXXXXX")"
trap 'rm -rf "$TEST_ROOT"' EXIT

mkdir -p "$TEST_ROOT/scripts/dev" "$TEST_ROOT/cmd/app" "$TEST_ROOT/internal/app"
cp "$ROOT"/templates/scripts/dev/{coverage,fuzz,benchmark,run-quiet}.sh "$TEST_ROOT/scripts/dev/"
cd "$TEST_ROOT"
printf 'module example.invalid/test\n\ngo 1.23.0\n' > go.mod
cat > cmd/app/main.go <<'EOF'
package main
func main() {}
EOF
cat > internal/app/doc.go <<'EOF'
package app
EOF

output="$(bash scripts/dev/coverage.sh 80)"
grep -F 'coverage: skipped' <<<"$output" >/dev/null
output="$(bash scripts/dev/fuzz.sh 1)"
grep -F 'fuzz: skipped' <<<"$output" >/dev/null
output="$(bash scripts/dev/benchmark.sh)"
grep -F 'benchmark: skipped' <<<"$output" >/dev/null

cat > internal/app/app.go <<'EOF'
package app
func Covered() int { return 1 }
func Uncovered() int { return 2 }
EOF
cat > internal/app/app_test.go <<'EOF'
package app
import "testing"
func TestCovered(t *testing.T) { Covered() }
EOF
if bash scripts/dev/coverage.sh 80 >/dev/null 2>&1; then
  printf 'coverage accepted an insufficiently covered application\n' >&2
  exit 1
fi
cat >> internal/app/app_test.go <<'EOF'
func TestUncovered(t *testing.T) { Uncovered() }
EOF
output="$(bash scripts/dev/coverage.sh 80)"
grep -F 'Coverage: 100.0%' <<<"$output" >/dev/null

mkdir -p second
cat > internal/app/targets_test.go <<'EOF'
package app
import "testing"
func TestMustNotRun(t *testing.T) { t.Fatal("ordinary test ran") }
func FuzzFirst(f *testing.F) { f.Fuzz(func(t *testing.T, s string) {}) }
func FuzzSecond(f *testing.F) { f.Fuzz(func(t *testing.T, s string) {}) }
func BenchmarkFirst(b *testing.B) {}
EOF
cat > second/targets_test.go <<'EOF'
package second
import "testing"
func FuzzOther(f *testing.F) { f.Fuzz(func(t *testing.T, s string) {}) }
func BenchmarkOther(b *testing.B) {}
EOF
output="$(GOMAXPROCS=2 bash scripts/dev/fuzz.sh 1)"
for target in FuzzFirst FuzzSecond FuzzOther; do
  grep -F "$target ... ok" <<<"$output" >/dev/null
done
output="$(bash scripts/dev/benchmark.sh)"
grep -F 'benchmark example.invalid/test/internal/app ... ok' <<<"$output" >/dev/null
grep -F 'benchmark example.invalid/test/second ... ok' <<<"$output" >/dev/null

printf 'verify script tests passed\n'
