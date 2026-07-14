# ADR-0008: Initial Module Boundaries

- **Status:** Accepted for Phase 1
- **Date:** 2026-07-14

## Context

The package needs a public core and tests without prematurely creating adapter, policy, authorization, executor, or reusable fixture modules.

## Decision

Expose one library product and source target named `SecureToolKitCore`. Add one XCTest target named `SecureToolKitTesting` that depends on the core but is not a product. Add no executable, adapter, macro, plugin, or testing-support library target.

## Consequences

- The public dependency graph has one platform-neutral module.
- Tests remain a separate compilation boundary.
- A future testing-support product requires a demonstrated consumer and security review, especially if it could fabricate trusted values.
- Later platform adapters can be separate targets without contaminating the core.

## Alternatives considered

- **Many feature modules now:** rejected because no runtime feature boundary exists in Phase 1.
- **Public `SecureToolKitTesting` library:** rejected because Phase 1 needs no reusable fixtures and trusted-value factories would be dangerous.
- **Single target including tests:** rejected because it would mix production API and test dependencies.
