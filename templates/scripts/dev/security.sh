#!/usr/bin/env bash
set -Eeuo pipefail

make --no-print-directory gosec govulncheck pre-push-secrets
