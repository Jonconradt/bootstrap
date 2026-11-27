.PHONY: test-go test-race test-fuzz test-cover benchmark

test-go:
	@go test -count=1 -shuffle=on ./...

test-race:
	@go test -count=1 -shuffle=on -race ./...

test-cover:
	@bash scripts/dev/coverage.sh $(COVERAGE_MINIMUM)

test-fuzz:
	@bash scripts/dev/fuzz.sh $(FUZZ_SECONDS)

benchmark:
	@bash scripts/dev/run-quiet.sh "benchmark" go test -p=1 -cpu=1 -bench=. -benchmem ./...
