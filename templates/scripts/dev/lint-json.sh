#!/usr/bin/env bash
set -Eeuo pipefail

python3 - <<'PY'
import json
import pathlib
import sys

failures = []
for path in pathlib.Path(".").rglob("*.json"):
    if any(part in {".git", "node_modules", "target", "dist"} for part in path.parts):
        continue
    try:
        json.loads(path.read_text(encoding="utf-8"))
    except (json.JSONDecodeError, UnicodeDecodeError) as exc:
        failures.append(f"{path}: {exc}")

if failures:
    print("\n".join(failures), file=sys.stderr)
    raise SystemExit(1)
PY
