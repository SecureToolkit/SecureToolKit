# ADR-0005: Provenance Model

- **Status:** Accepted for Phase 0
- **Date:** 2026-07-14

## Context

Indirect prompt injection and malicious tool output act through content that influenced a proposal. Tracking only the final model message or arguments loses important security context. At the same time, a provenance claim is not automatically trustworthy.

## Decision

SecureToolKit will represent both `Provenance` (origin, custody, transformations, and verification of a value) and `Influence` (content or systems that may have shaped a proposal). Missing, unknown, unverifiable, or model-asserted provenance is untrusted. Trust upgrades require authorized, verifiable host evidence and are explicit; trust does not propagate merely through trusted transport or tools.

## Consequences

- Evaluation inputs can distinguish direct values from indirect influences.
- Hosts must preserve relevant lineage; omission cannot be detected reliably by the core.
- Policies for high-risk actions should conservatively handle incomplete influence data.
- Provenance records must avoid copying secrets or raw prompts by default.

## Alternatives considered

- **Trust source labels from the model:** rejected because they are attacker-controlled claims.
- **Track only the final proposal:** rejected because it misses indirect injection paths.
- **Treat output of registered tools as trusted:** rejected because registration does not validate arbitrary content.

## Open questions

Attestation format, issuer governance, trust taxonomy, transformation lineage, privacy limits, completeness signals, and revocation are deferred to Phase 4.
