.PHONY: pre-push security-go gosec govulncheck pre-push-secrets

pre-push: lint test pre-push-secrets gosec govulncheck
	@echo "pre-push: all checks passed"

security-go:
	@bash scripts/dev/security.sh

gosec:
	@bash scripts/dev/run-quiet.sh "gosec" go run github.com/securego/gosec/v2/cmd/gosec@$(GOSEC_VERSION) -quiet ./...

govulncheck:
	@bash scripts/dev/run-quiet.sh "govulncheck" go run golang.org/x/vuln/cmd/govulncheck@$(GOVULNCHECK_VERSION) ./...

pre-push-secrets:
	@bash scripts/dev/pre-push-secrets.sh "$(PUSH_BASE)" "$(GITLEAKS_VERSION)"
