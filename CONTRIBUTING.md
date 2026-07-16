# Contributing to SecureToolKit

SecureToolKit is currently in RC0.2 security remediation over Phase 6.
ADR-0036 through ADR-0041 and `docs/RC0_2_SECURITY_REMEDIATION.md`
supersede contradictory historical phase prose.
Contributions must preserve the architecture contract, exact registry/schema/tool
continuity, argument-derived resources, capability-bound host authority,
intent/provenance/influence bindings, deterministic policy, structural
authorization, and execution boundary. Do not introduce Phase 7 confirmation or
later behavior without explicit phase approval.

## Before contributing

Read, in order:

1. [AGENTS.md](AGENTS.md)
2. [VISION.md](VISION.md)
3. [SECURITY_MODEL.md](SECURITY_MODEL.md)
4. [SECURITY_INVARIANTS.md](SECURITY_INVARIANTS.md)
5. [ARCHITECTURE.md](ARCHITECTURE.md)
6. [API_DESIGN.md](API_DESIGN.md)
7. [THREAT_MODEL.md](THREAT_MODEL.md)
8. Relevant records in [docs/adr](docs/adr)

## Change discipline

- Work on one approved roadmap phase at a time.
- State the security objective, scope, and non-goals of the change.
- Do not broaden scope without documenting why and obtaining review.
- Preserve the rule that models propose, SecureToolKit decides, and hosts execute.
- Treat new public fields, enum cases, schemas, and defaults as security decisions.
- Document public APIs and include usage examples.
- Add negative tests for every applicable invariant and threat.
- Never weaken or remove a security test solely to make a change pass.
- Never silently fall back when policy, provenance, verification, storage, cryptography, trusted time, audit, or confirmation is required.
- Avoid secrets, raw prompts, tokens, personal data, and production records in tests, issues, logs, and examples.

## Architecture decisions

A change requires a new or superseding ADR when it alters a trust boundary, authority source, policy semantics, canonical representation, artifact format, provenance/trust semantics, single-use behavior, audit integrity, public module boundary, or executor contract. ADRs record context, decision, consequences, alternatives, and unresolved questions.

## Implementation expectations (Phase 1 onward)

- Swift 6 strict concurrency and `Sendable` correctness.
- Immutable values by default; actors only for shared mutable state.
- No hidden global state or dependency injection framework.
- Platform-neutral core with platform-specific code in separate adapter modules.
- Dependency-free package unless a future ADR and phase explicitly approve a dependency.
- Deterministic tests independent of locale, clock, randomness, network, and collection ordering unless those inputs are explicitly controlled.
- Registry identity changes require negative tests for invalid syntax, Unicode/confusables, collision, exact versioning, lifecycle, snapshot staleness, limits, and insertion-order independence.
- Registry publication APIs must remain host-configuration operations and must never accept proposals, executable behavior, endpoints, arbitrary metadata dictionaries, or implicit administrative authority.
- Raw Phase 4 claims must remain visibly untrusted; validated authority,
  attestation, context, intent, lineage, completeness, and `EvaluationInput`
  values must not gain public initializers.
- Host attestation roles must remain least-authority and fact-specific. Wrong
  issuer, role, scope, fact, or freshness must fail closed.
- Time must remain explicit integer input. Do not read a clock or claim trusted
  time in Phase 4.
- Provenance verification must not imply trusted content, and influence
  completeness must remain local to an exact named collection boundary.
- Phase 5 policy changes must preserve full-rule evaluation, strict indeterminate
  denial, deny > confirmation > allow precedence, exact version lookup, bounded
  trees, and intersection-only capability/resource semantics.
- Never add a public `PolicyDecision` initializer, default/global policy, dynamic
  predicate, canonical-byte parser, hidden clock, or conversion from allow to
  authorization.

## Review checklist

- Does any model-controlled value create or expand authority?
- Are unknown, absent, stale, malformed, or unverifiable inputs rejected?
- Can model-controlled data reach an authority-sensitive validator, trust
  upgrade, authenticated context, or complete-influence construction path?
- Do subject, tenant, session, request, renewal, attestation, and collection
  boundaries match exactly?
- Are tool identity and all security-relevant arguments canonically bound?
- Are capabilities intersected rather than unioned?
- Are expiry, replay, duplicate, and concurrency failures covered?
- Does execution remain outside the library?
- Are audit and diagnostics privacy-minimized?
- Are risks, migration, and compatibility consequences documented?
- Does the complete test and validation suite pass?

## Reporting security issues

A private security reporting channel has not yet been established. Do not publish exploitable details in a public issue. Before the first release, the project must adopt a security policy, supported-version policy, response target, and private contact method.
