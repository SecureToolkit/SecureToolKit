# Phase 7 S01 Structural Checker Engineering Erratum

- Status: Engineering-governance correction
- Scope: Slice S01 structural compatibility only
- Protocol effect: None

## Context

The accepted Phase 7 implementation roadmap requires the internal production
file `Sources/SecureToolKitCore/AuthorizationChecks.swift` for Slice S01. Slice
S01 extracts frozen Phase 6 issuance and Validation checks into that shared,
pure helper without changing observable behavior.

The pre-S01 Phase 6 structural checker could not anticipate this subsequently
authorized topology. It required the `Authorization*.swift` inventory to equal
the five pre-S01 filenames and required several proof tokens to remain inside
the former issuer and validator method bodies. The checker therefore rejected
the roadmap-mandated helper before evaluating the unchanged proof obligations.

## Correction

This erratum authorizes only an engineering-governance correction to
`Scripts/check_phase6_structure.py`:

1. the exact permitted Phase 6 Authorization source inventory includes
   `AuthorizationChecks.swift` and no other new `Authorization*.swift` file;
2. extracted proof obligations are checked in the internal shared helper that
   is now their authoritative location;
3. issuer-specific and validator-specific obligations remain checked in their
   respective public transition bodies; and
4. exact, ordered delegation from those bodies to the shared helper is checked
   fail closed.

The correction may change only checker topology and proof-location
expectations. It must continue to reject missing or additional Authorization
files, public or stateful helper exposure, bypass or duplication of security
paths, missing proof obligations, reordered delegation, Phase 7 artifacts or
transitions, and side-effect capabilities.

## Non-effects

This is not a protocol change. Phase 6 observable semantics remain frozen. The
correction modifies no frozen protocol, accepted architecture, implementation
contract, conformance specification, roadmap semantic, public API,
representation, canonicalization rule, failure reason, failure order, safe
field, limit, issuance behavior, Validation behavior, Consumption contract, or
Execution boundary.

No previously accepted document is amended or superseded. Slice S01 remains
unaccepted until the corrected checker and every required S01 gate pass without
waiver.
