# ADR-0042: Human Confirmation Semantics

- Status: Accepted
- Date: 2026-07-17

## Context

The frozen Phase 1–6 protocol can produce either a `requireConfirmation` outcome
or an `allow` outcome retaining an exact `requireConfirmation` obligation. It
deliberately cannot collect confirmation or issue Authorization while either
confirmation requirement remains unsatisfied. Phase 7 must add human
confirmation without converting confirmation into authority, changing policy
precedence, weakening exact binding, or conflating Validation, Consumption, and
Execution.

## Decision

Phase 7 models confirmation as separate immutable Host-controlled evidence. Both
policy trigger paths derive the same Confirmation Requirement and retain the
unchanged original Decision. Deny and indeterminate states remain ineligible,
and non-confirmation obligations remain independently enforced.

A complete immutable pre-response Confirmation Challenge Binding binds the
confirmation-requiring operation and prospective Authorization using only state
available before presentation and response. A controlled Challenge contains
that exact Binding. It contains no Confirmation Identity, response-produced
authority evidence, response, confirmation time or expiry, issued Authorization,
or completed Consumption Binding.

Confirmation Authority is a distinct semantic Host Role Authority and fact
class. Authentication and confirmation roles may be assigned to one component
only by explicit configuration and remain distinct even when co-located.
Authentication success alone is not confirmation and cannot produce
confirmation evidence or broaden the common entitlement ceiling.

The closed response values are `affirmative` and `nonAffirmative`. Only an
explicit authenticated `affirmative` response by the exact bound subject to the
exact Challenge can produce an affirmative Artifact. Affirmation is never
inferred from silence, timeout, display interaction, prior activity,
authentication, session continuation, Model output, unrelated state, or a
default.

The post-response Confirmation Artifact Binding contains the exact complete
Challenge Binding, Confirmation Identity, exact Confirmation Authority evidence,
exact response, inclusive `confirmedAt`, and exclusive Confirmation expiry. It
contains no issued Authorization or completed Consumption Binding. Complete
typed structural equality is required; identifiers and canonicalization-v1 bytes
are insufficient.

Pure confirmation validation occurs before issuance and checks both Bindings,
the response, authority/domain/subject continuity, Challenge validity at
`confirmedAt`, Confirmation validity at the supplied time, and every prospective
Authorization field. It does not compare a completed Consumption Binding.

Challenge validity is evaluated at response collection. Confirmation must occur
at or after Challenge issuance and strictly before its exclusive expiry. Once a
valid affirmative Artifact exists, later Challenge expiry alone does not
invalidate it or confirmed issuance; the Artifact's own expiry and every other
prospective validity constraint remain active.

Confirmation does not mutate the Policy Decision. Deny remains terminal.
Confirmed issuance is a new Phase 7 eligibility path that preserves and repeats
every frozen issuance check while adding exact confirmation checks. The frozen
Phase 6 representation and issuer behavior remain unchanged. Confirmed issuance
constructs the Phase 7 Authorization and then the final non-circular
Authorization Consumption Binding from the complete frozen binding, exact
Challenge Binding, and exact Artifact Binding. No value directly or transitively
contains itself.

Confirmation and Authorization validation are pure and non-consuming. One
Confirmation Artifact Binding binds one exact prospective Authorization and
every input needed for its future Consumption Binding. Host-owned successful
atomic Consumption remains mandatory before any protected side effect. Phase 7
implements no store, Consumption transition, or Execution.

## Consequences

Changed request, input, policy, Decision, subject, Host domain, scope, lifetime,
freshness, replay, Consumption, Challenge, or Confirmation content requires a
new Challenge and affirmative confirmation. Confirmation cannot be replayed for
a renewal or a different logical operation. A `nonAffirmative` response is
terminal for its Challenge; timeout or invalid response produces no Artifact;
retry requires a new Challenge Identity and authenticated response.

Explicit time supports deterministic freshness checks but provides no trusted
clock or rollback protection. Confirmation identities remain correlation only.
Cryptography, persistence, revocation, audit, networking, UI, wire formats,
third-party approval, Consumption, and Execution remain outside Phase 7.

A separate implementation contract must accept finite bounds, versions, exact
Binding and Validation Context fields, closed vocabularies, controlled semantic
roles and construction boundaries, deterministic ordering and duplicates,
privacy-safe errors, presentation-field requirements, compatibility/migration,
access control, and negative tests before implementation begins.
