#!/usr/bin/env bash
set -Eeuo pipefail

seconds="${1:?fuzz duration required}"
go test -fuzz=Fuzz -fuzztime="${seconds}s" ./...
