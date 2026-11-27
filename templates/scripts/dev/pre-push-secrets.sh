#!/usr/bin/env bash
set -Eeuo pipefail

push_base="${1:-}"
gitleaks_version="${2:?gitleaks version required}"

if [[ -n "$push_base" ]]; then
  log_opts="$push_base..HEAD"
else
  log_opts="HEAD"
fi

go run "github.com/zricethezav/gitleaks/v8@$gitleaks_version" \
  git --platform github --redact --verbose --log-opts="$log_opts" .
