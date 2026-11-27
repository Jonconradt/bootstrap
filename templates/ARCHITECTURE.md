# Architecture

Executable `main` packages live below `cmd/`. Shared private behavior belongs in
`internal/`. The Makefile is the public developer automation interface.

Generated automation is separated into toolchain, lint, test, security, build,
and release domains.
