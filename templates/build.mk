.PHONY: build-go install-go

export VERSION

build-go:
	@mkdir -p dist
	@go build -trimpath -buildvcs=true -ldflags "-X main.version=$${VERSION:-dev}" -o dist/$(REPOSITORY) ./cmd/$(REPOSITORY)

install-go:
	@go install ./cmd/$(REPOSITORY)
