#!/usr/bin/env bash
set -Eeuo pipefail

make verify-lint verify-test verify-race verify-cover verify-vet verify-staticcheck verify-security verify-fuzz verify-benchmark
