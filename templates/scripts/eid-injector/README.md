# EID injector

The pre-commit hook runs this tool on staged Go files. It ensures structured
`log/slog` calls end with an `"EID"` key and an eight-character alphanumeric
identifier, and adds an EID to error-valued `toolCommandResult` literals.

Run it on selected files with:

```sh
go run ./scripts/eid-injector -- file1.go file2.go
```

Use `--all` to scan all Go files and apply additional repository-wide EID
validation and de-duplication.
