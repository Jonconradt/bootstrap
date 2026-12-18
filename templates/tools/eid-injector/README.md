# EID injector

The pre-commit hook runs this tool on staged Go files. It ensures structured
`log/slog` calls end with an `"EID"` key and an eight-character alphanumeric
identifier.

Run it on selected files with:

```sh
go -C tools/eid-injector run . --root ../.. -- file1.go file2.go
```

Use `--all` to scan all Go files and apply additional repository-wide EID
de-duplication. The tool has its own Go module, so it is not included in the
project's `go test ./...` or other module-wide Go checks. `make verify-tool`
runs its race tests, lint, and security scans; `make verify` and `make pre-push`
also run this gate.
