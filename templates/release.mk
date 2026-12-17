.PHONY: release-check release-binary

release-check:
	@bash scripts/release/check.sh

release-binary:
	@printf 'dist/%s\n' "$(REPOSITORY)"
