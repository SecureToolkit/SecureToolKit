# Phase 1 Decisions

This document summarizes the decisions that unblock the package skeleton. The normative rationale and consequences are in ADR-0007 through ADR-0011.

## Toolchain and platforms

- Minimum toolchain: Swift 6.0 with `swift-tools-version: 6.0`.
- Language mode: Swift 6, which enables complete strict-concurrency checking.
- Apple deployment declarations: macOS 13, iOS 16, tvOS 16, watchOS 9, and visionOS 1.
- Initial non-Apple baseline: Ubuntu 22.04 with the official Swift 6.0 toolchain image.
- CI execution: Ubuntu/Swift 6.0 and macOS 15/Swift 6.
- Windows and non-macOS Apple SDK builds are not claimed as tested in Phase 1.

## Modules

- `SecureToolKitCore` is the only library product and source target.
- `SecureToolKitTesting` is an XCTest target, not a library product.
- There are no executable, macro, plugin, adapter, or executor targets.

This is the smallest structure that preserves a platform-neutral core and a separate test boundary. A reusable testing-support product would add API and authority-fixture risks without a Phase 1 consumer.

## Concurrency and value semantics

- All public domain shells explicitly conform to `Sendable`.
- Immutable structs and closed enums are the default.
- Identifiers and genuine records conform to `Hashable`.
- No actor is introduced because Phase 1 has no shared mutable state.
- No hidden clock, randomness, singleton, or global mutable state exists.

## Construction policy

- Nominal identifiers are publicly constructible because identifier generation is a host responsibility; construction does not validate or grant authority.
- Untrusted proposals, provenance, influence, definitions, capabilities, and non-authoritative policy-decision evidence are publicly constructible.
- `UserIntentEnvelope`, `SecurityContext`, `Authorization`, `ApprovalChallenge`, and `AuditEvent` have no public initializer because ordinary construction could be mistaken for authenticated or authoritative state.
- `TrustClass` has only `unknown` and `untrusted` in Phase 1. Trusted provenance requires the Phase 4 attestation design.

## Serialization

No public security-domain type conforms to `Codable`, `Encodable`, or `Decodable`. Phase 1 proposal arguments used a host-defined generic immutable value solely to avoid selecting a wire, schema, or canonical representation. Phase 3 replaced that temporary shape with the closed `StructuredObject` model and validates host-parsed values without decoding.

## Formatting and linting

- The selected formatter and syntax linter is the Swift 6 toolchain's `swift format` command using the checked-in `.swift-format` configuration.
- SwiftLint is not adopted because it would add a third-party tool and overlapping policy without a demonstrated Phase 1 need.
- A repository script checks architecture properties that formatting and XCTest cannot prove.

## CI

The workflow contains:

1. An Ubuntu structural-contract job.
2. An Ubuntu 22.04 job in the official Swift 6.0 container.
3. A macOS 15 job that fails unless the selected toolchain reports Swift 6.

Each Swift job describes the package, builds, tests, and runs strict formatting lint. The workflow configuration does not constitute a passing result until GitHub Actions executes it.

## License

Apache License 2.0 is selected. Compared with MIT, it adds an explicit patent grant, patent-termination protection, contribution treatment, and notice obligations that better fit a security library intended for enterprise and financial adoption. Its additional compliance text is accepted as a worthwhile tradeoff.

## Still unresolved

- Private security-reporting contact and response targets.
- Code of conduct and maintainer governance.
- Canonical serialization and schema language (Phase 3).
- Intent/provenance attestation (Phase 4).
- Policy representation (Phase 5).
- Authorization protection, trusted time, and atomic consumption (Phase 6).
- Confirmation adapters (Phase 7) and audit integrity/anchoring (Phase 8).

Phase 1 validated locally on macOS/Apple Silicon using Swift 6.
swift package describe, swift build, swift test, swift format lint,
and Scripts/check_phase1_structure.py passed.

Ubuntu CI remains pending until the repository is mirrored to GitHub
or the workflow is executed in another compatible CI environment.
