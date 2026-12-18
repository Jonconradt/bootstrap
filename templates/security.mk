.PHONY: pre-push security-go gosec govulncheck pre-push-secrets

pre-push: lint test verify-tool pre-push-secrets gosec govulncheck
	@echo "pre-push: all checks passed"

security-go:
	@bash scripts/dev/security.sh

gosec:
	@bash scripts/dev/run-quiet.sh "gosec" go run github.com/securego/gosec/v2/cmd/gosec@$(GOSEC_VERSION) -quiet ./...

govulncheck:
	@if bash scripts/dev/run-quiet.sh "govulncheck" go run golang.org/x/vuln/cmd/govulncheck@$(GOVULNCHECK_VERSION) ./...; then \
		:; \
	else \
		status=$$?; \
		printf '\nHow to fix govulncheck failures:\n'; \
		printf 'Review the error above. If Go or dependencies need updating:\n'; \
		printf '1. Update Go using your package manager and check: go version\n'; \
		printf '2. Run: bash scripts/dev/update-go-dependencies.sh\n'; \
		exit $$status; \
	fi

pre-push-secrets:
	@bash scripts/dev/pre-push-secrets.sh "$(PUSH_BASE)" "$(GITLEAKS_VERSION)"
