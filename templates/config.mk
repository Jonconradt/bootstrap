GO ?= go
REPOSITORY := repository
GO_VERSION := 1.23.6
GOLANGCI_LINT_VERSION ?= v2.15.0
GOSEC_VERSION ?= v2.30.0
GOVULNCHECK_VERSION ?= v1.10.0
STATICCHECK_VERSION ?= 2026.2.2
GITLEAKS_VERSION ?= v8.30.1
YAMLFMT_VERSION ?= v0.21.0
RUFF_VERSION ?= 0.17.6
MARKDOWNLINT_CLI2_VERSION ?= 0.24.2
HTML_VALIDATE_VERSION ?= 11.22.1
ACTIONLINT_VERSION ?= v1.7.12
NODE_VERSION ?= lts/*
COVERAGE_MINIMUM ?= 80
FUZZ_SECONDS ?= 30
V ?= 0

MAKE_JOBS ?= $(shell getconf _NPROCESSORS_ONLN 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 1)
ifeq ($(MAKELEVEL),0)
ifeq ($(strip $(filter j -j%,$(MAKEFLAGS))),)
MAKEFLAGS += -j$(MAKE_JOBS)
endif
endif

ifeq ($(shell uname -s),Linux)
export PATH := $(HOME)/.local/bin:$(HOME)/go/bin:$(PATH)
else ifeq ($(shell uname -s),Darwin)
export PATH := $(HOME)/.local/bin:$(HOME)/go/bin:$(PATH)
endif
