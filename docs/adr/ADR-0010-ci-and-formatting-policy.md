# ADR-0010: CI and Formatting Policy

- **Status:** Accepted for Phase 1
- **Date:** 2026-07-14

## Context

Phase 1 requires repeatable strict-concurrency compilation, tests, documentation hygiene, and checks for architectural properties that XCTest cannot prove. The current Windows workstation lacks Swift.

## Decision

Configure GitHub Actions with an Ubuntu structural check, an Ubuntu 22.04 job using the official Swift 6.0 container, and a macOS 15 job requiring Swift 6. Each Swift job describes, builds, tests, and formatting-lints the package. Use the toolchain-provided `swift format` with a checked-in configuration. Do not adopt SwiftLint or a third-party package dependency. Pin the checkout action by commit.

## Consequences

- Minimum Swift 6.0 behavior is exercised on Linux when CI runs.
- macOS validates the Apple host build, while other Apple deployment targets remain configuration-only.
- Structural checks fail closed on executables, dependencies, Apple-only core imports, serialization conformance, public authority construction, and missing documentation.
- CI configuration is not reported as passing until an actual workflow run succeeds.

## Alternatives considered

- **Rely only on XCTest:** rejected because negative API shape and manifest properties need source-level checks.
- **SwiftLint:** rejected as an unnecessary third-party tool for Phase 1.
- **Claim Windows support:** rejected until a Swift-enabled Windows job is configured and executed.
