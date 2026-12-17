.PHONY: lint-go lint-go-format lint-changed lint-shell lint-docs lint-markdown lint-yaml lint-json lint-html lint-javascript lint-python lint-actions vet staticcheck

lint-go: lint-go-format
	@go vet ./...
	@go run honnef.co/go/tools/cmd/staticcheck@$(STATICCHECK_VERSION) ./...
	@go run github.com/golangci/golangci-lint/v2/cmd/golangci-lint@$(GOLANGCI_LINT_VERSION) run --allow-serial-runners ./...

lint-go-format:
	@gofmt -l . | (! grep .)

lint-changed:
	@if git rev-parse --verify HEAD >/dev/null 2>&1; then \
		go run github.com/golangci/golangci-lint/v2/cmd/golangci-lint@$(GOLANGCI_LINT_VERSION) run --allow-serial-runners --new-from-rev=HEAD ./...; \
	else \
		go run github.com/golangci/golangci-lint/v2/cmd/golangci-lint@$(GOLANGCI_LINT_VERSION) run --allow-serial-runners ./...; \
	fi

vet:
	@go vet ./...

staticcheck:
	@go run honnef.co/go/tools/cmd/staticcheck@$(STATICCHECK_VERSION) ./...

lint-shell:
	@bash scripts/dev/lint-shell.sh

lint-docs:
	@bash scripts/dev/lint-docs.sh

lint-markdown:
	@if find . -type f -name '*.md' -not -path './.git/*' -not -path './node_modules/*' -not -path './dist/*' | grep -q .; then \
		command -v npx >/dev/null 2>&1 || { echo "Markdown lint requires Node/npm on PATH" >&2; exit 1; }; \
		npx --yes markdownlint-cli2@$(MARKDOWNLINT_CLI2_VERSION) "**/*.md" "!dist/**" "!.venv/**" "!node_modules/**" "!**/node_modules/**" "!**/target/**"; \
	fi

lint-yaml:
	@if find . -type f \( -name '*.yml' -o -name '*.yaml' \) -not -path './.git/*' | grep -q .; then \
		bash scripts/dev/lint-yaml.sh $(YAMLFMT_VERSION); \
	fi

lint-json:
	@bash scripts/dev/lint-json.sh

lint-html:
	@if find . -type f -name '*.html' -not -path './.git/*' | grep -q .; then \
		command -v npx >/dev/null 2>&1 || { echo "HTML lint requires Node/npm on PATH" >&2; exit 1; }; \
		npx --yes html-validate@$(HTML_VALIDATE_VERSION) $$(find . -type f -name '*.html' -not -path './.git/*'); \
	fi

lint-javascript:
	@bash scripts/dev/lint-javascript.sh

lint-python:
	@if find . -type f -name '*.py' -not -path './.git/*' | grep -q .; then \
		if command -v uvx >/dev/null 2>&1; then \
			uvx ruff@$(RUFF_VERSION) check .; \
			uvx ruff@$(RUFF_VERSION) format --check .; \
		else \
			echo "Python lint requires uv/uvx on PATH" >&2; \
			exit 1; \
		fi; \
	fi

lint-actions:
	@bash scripts/dev/lint-actions.sh $(ACTIONLINT_VERSION)
