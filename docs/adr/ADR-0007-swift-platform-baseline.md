# ADR-0007: Swift and Platform Baseline

- **Status:** Accepted for Phase 1
- **Date:** 2026-07-14

## Context

Phase 1 requires explicit Swift 6 concurrency semantics and initial Apple/non-Apple support without claiming platforms that are not exercised.

## Decision

Use Swift 6.0 as the minimum toolchain, `swift-tools-version: 6.0`, and Swift 6 language mode. Declare macOS 13, iOS 16, tvOS 16, watchOS 9, and visionOS 1 deployment minima. Use Ubuntu 22.04 as the initial non-Apple baseline. Phase 1 CI exercises Ubuntu/Swift 6.0 and macOS 15/Swift 6. Windows and non-macOS Apple SDK builds are not yet claimed as tested.

## Consequences

- Strict concurrency is a language-mode guarantee rather than an unsafe compiler flag.
- Public shells must be `Sendable` and avoid unavailable platform APIs.
- Deployment declarations do not imply CI validation; unexecuted platforms remain explicitly identified.
- Supporting Windows requires a future executed CI/toolchain decision, not an assumption based on platform-neutral source.

## Alternatives considered

- **Swift 5 compatibility mode:** rejected because it weakens the explicit Swift 6 concurrency baseline.
- **Apple-only support:** rejected because the core is intended to remain platform-neutral.
- **Declare Windows immediately:** rejected because no Swift-enabled Windows validation is currently configured or executed.
