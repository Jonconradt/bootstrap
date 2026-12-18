include config.mk
include lint.mk
include test.mk
include security.mk
include build.mk
include release.mk

SHELL := /bin/bash
.DEFAULT_GOAL := all

.PHONY: all config hooks-install lint lint-changed lint-multilang test security verify verify-ci verify-tool verify-lint verify-test verify-race verify-cover verify-vet verify-staticcheck verify-security verify-fuzz verify-benchmark pre-push build install release release-rollback

all: verify build

config:
	@bash scripts/dev/config.sh

lint:
	@$(MAKE) --no-print-directory lint-go lint-shell lint-docs lint-markdown lint-yaml lint-json lint-html lint-javascript lint-python lint-actions

lint-multilang:
	@$(MAKE) --no-print-directory lint-markdown lint-yaml lint-json lint-html lint-javascript lint-python lint-actions

test:
	@$(MAKE) --no-print-directory test-go

security:
	@$(MAKE) --no-print-directory security-go

verify: verify-tool verify-lint verify-test verify-race verify-cover verify-vet verify-staticcheck verify-security verify-fuzz verify-benchmark
	@echo "verify: all checks passed"

verify-tool:
	@go -C tools/eid-injector test -count=1 -race ./...
	@go -C tools/eid-injector run github.com/golangci/golangci-lint/v2/cmd/golangci-lint@$(GOLANGCI_LINT_VERSION) run --allow-serial-runners ./...
	@go -C tools/eid-injector run github.com/securego/gosec/v2/cmd/gosec@$(GOSEC_VERSION) -quiet ./...
	@go -C tools/eid-injector run golang.org/x/vuln/cmd/govulncheck@$(GOVULNCHECK_VERSION) ./...

verify-lint:
	@bash scripts/dev/run-quiet.sh "lint" $(MAKE) --no-print-directory lint

verify-test:
	@bash scripts/dev/run-quiet.sh "test" $(MAKE) --no-print-directory test

verify-race:
	@bash scripts/dev/run-quiet.sh "test-race" $(MAKE) --no-print-directory test-race

verify-cover:
	@bash scripts/dev/run-quiet.sh "test-cover" $(MAKE) --no-print-directory test-cover

verify-vet:
	@bash scripts/dev/run-quiet.sh "vet" $(MAKE) --no-print-directory vet

verify-staticcheck:
	@bash scripts/dev/run-quiet.sh "staticcheck" $(MAKE) --no-print-directory staticcheck

verify-security:
	@bash scripts/dev/run-quiet.sh "security" $(MAKE) --no-print-directory security

verify-fuzz:
	@bash scripts/dev/run-quiet.sh "test-fuzz" $(MAKE) --no-print-directory test-fuzz

verify-benchmark: verify-lint verify-test verify-race verify-cover verify-vet verify-staticcheck verify-security verify-fuzz
	@bash scripts/dev/run-quiet.sh "benchmark" $(MAKE) --no-print-directory benchmark

verify-ci:
	@$(MAKE) --no-print-directory pre-push


build:
	@$(MAKE) --no-print-directory build-go

install:
	@$(MAKE) --no-print-directory install-go

release:
	@bash scripts/release/release.sh "$(VERSION)"

release-rollback:
	@bash scripts/release/rollback.sh "$(BAD_VERSION)" "$(GOOD_VERSION)"
