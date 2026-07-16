# ADR-0020: Authenticated Intent Model

- **Status:** Accepted for Phase 4
- **Date:** 2026-07-15

## Context

Free-form user text and model interpretations cannot establish authority. Intent
must bind an authenticated subject to an exact, bounded action without silently
including future tools, capabilities, or resources.

## Decision

Use public untrusted `UserIntentClaim` data and controlled
`UserIntentEnvelope` validation. A validated envelope requires a matching fresh
`intentCaptureAuthority` attestation and binds subject, tenant, exact session or
explicit session independence, validity, positive renewal generation, intended
capabilities, exact resources, and one closed target.

Targets are either one exact `CanonicalRequest` or one exact
`ToolDefinitionReference`. No general intent, wildcard, all-resource,
all-capability, any-tool, semantic matching, or broader task scope exists.
Capabilities/resources are nonempty bounded upper bounds and are not grants.
Optional display text is non-authoritative.

## Consequences

- High-risk hosts can bind directly to canonical bytes through value equality.
- A bounded-tool intent cannot silently include a later definition or version.
- Changed request, identity, session, or renewal requires a new compatible
  validation path.
- Broader session-task intent remains unavailable until a safe closed constraint
  model is reviewed.
- Phase 5 still decides how intended scope constrains policy; Phase 4 never
  allows an action.

## Alternatives considered

- **Free-form or semantically classified intent:** rejected because model or
  heuristic interpretation cannot create authority.
- **Wildcard/general intent:** rejected because missing scope must not mean
  unrestricted scope.
- **Capability-only intent:** rejected because tool and exact resource bounds
  would be lost.

## RC0.2 supersession

ADR-0038 permits exact empty resource intent for genuinely resource-free
canonical requests. Empty remains no authority and never wildcard.
