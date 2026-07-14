# ADR-0011: Initial Open Source License

- **Status:** Accepted for Phase 1
- **Date:** 2026-07-14

## Context

The repository is intended for open-source use in enterprise, financial, and local AI systems. Phase 0 left the license unresolved. The initial choice is between permissive MIT and Apache License 2.0 terms.

## Decision

License SecureToolKit under Apache License 2.0.

## Consequences

- Users receive an explicit copyright and patent license.
- Patent litigation can terminate the patent grant as described by the license.
- Redistributors must preserve the license and applicable notices and identify modified files.
- The license is longer and imposes more notice process than MIT, which is accepted for clearer enterprise and contributor patent terms.
- A private security-reporting process is still required before release; the license does not resolve governance.

## Alternatives considered

- **MIT:** attractive for brevity and broad adoption, but it has no comparable express patent grant or patent-termination language.
- **Copyleft license:** not selected because the current goal is broad integration into proprietary and open-source hosts; a change would require maintainer and community governance.
