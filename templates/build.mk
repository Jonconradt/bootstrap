.PHONY: build-go install-go

build-go:
	@mkdir -p dist
	@go build -trimpath -buildvcs=true -o dist/$(REPOSITORY) ./cmd/$(REPOSITORY)

install-go:
	@go install ./cmd/$(REPOSITORY)
