# Security Model

## Security objective

Prevent untrusted model output and untrusted influences from becoming execution authority without strict validation, deterministic policy evaluation, authenticated host context, and—where required—explicit host-mediated confirmation.

## Authorities and trust domains

### Untrusted inputs

- Model-generated tool names, arguments, explanations, confidence, and claimed urgency.
- Retrieved documents, web content, memory, and tool output.
- Provenance that is missing, unverifiable, or supplied by the model.
- Unknown fields, enum cases, schema versions, tool identities, policy versions, and capability claims.

These inputs may cause denial or escalation. They can never independently cause authorization.

### Authenticated host context

The host establishes subject identity, session state, assurance classification,
tenant, delegated-authority reference, time facts, and later confirmation result.
Phase 4 consumes raw claims only through controlled validators requiring exact
issuer, least-authority role, exact structural fact, scope, and freshness
bindings. Fact bindings cover all security-relevant claim values, preventing
same-ID substitution. Model content cannot create or upgrade them. Phase 4 attestations are structured
non-cryptographic evidence; trusted time, signatures, trust stores, and identity
provider integration remain host/later-phase responsibilities.

### SecureToolKit

Within its trust boundary, SecureToolKit is responsible for registry lookup, strict validation of host-parsed structured values, canonicalization, intent/provenance binding, deterministic policy evaluation, authorization construction, idempotency contracts, and privacy-minimized audit event production. Wire parsing remains a host responsibility and must preserve duplicates and exact value types.

### Host application

The host owns authentication, adapter implementations, policy provisioning, trusted clock and randomness facilities, secure key/storage facilities when later phases require them, confirmation presentation and collection, authorization verification/consumption integration, and execution. A compromised or dishonest host is outside the security guarantee.

## Decision authority

Authorization can originate only from authenticated host context evaluated under an installed, versioned policy. A model proposal is an object of evaluation, never an authority source. A semantic classifier or model may recommend denial or escalation but cannot produce an allow decision.

The only terminal policy outcomes are conceptually:

- **deny** — no authorization can be issued;
- **require confirmation** — a bound challenge must be satisfied by authenticated host context before issuance;
- **allow** — policy permits issuance subject to all invariant checks.

Missing policy is denial. An indeterminate result is denial unless an installed deterministic policy explicitly maps that condition to a stricter, host-confirmed flow; it is never implicit allow.

## Authorization artifact

An `Authorization` is evidence that a specific, versioned decision permitted one action. Its conceptual bindings include:

- authorization and decision identifiers;
- authenticated subject and relevant security-context identity;
- exact registered tool identity and definition version;
- exact canonical arguments or their collision-resistant commitment;
- granted capabilities, never exceeding the tool definition and host authority;
- intent-envelope identity;
- policy identity and version;
- issue and expiry bounds from a trusted clock;
- single-use consumption identity and idempotency scope;
- confirmation binding when confirmation was required.

The artifact format, cryptographic protection, and atomic consumption mechanism are deliberately open Phase 0 decisions. No implementation may claim single-use security until the host/storage protocol can enforce atomic consumption.

## Canonical binding

Approval and authorization bind to a canonical representation produced only after strict schema validation. Canonicalization must be versioned, deterministic, locale-independent, reject ambiguous numeric or textual forms, and cover the tool identity plus every security-relevant argument. Display rendering is not the canonical representation.

Any change to tool identity, definition version, schema version, canonicalization version, arguments, subject, intent, policy, capabilities, or required context invalidates an earlier approval or authorization.

## Provenance and influence

`Provenance` records where a value came from and what verification exists. Missing provenance is equivalent to untrusted provenance. `Influence` records untrusted material that may have shaped a proposal even when it is not copied into arguments. Trust does not transitively increase: trusted transport does not make retrieved content trusted, and a trusted tool does not make arbitrary tool output authoritative.

Phase 4 makes that distinction concrete. Public provenance and influence claims
contain only closed classifications and privacy-safe references. Missing
provenance produces unknown coverage. `hostVerified` means that a provenance
record and supported transformation lineage matched host evidence; it never
asserts that arbitrary content is correct. Semantic/model transformations block
trust upgrade.

Influence completeness is unknown, partial, or collector-attested complete per
exact collection boundary. Complete means complete only within that collector's
documented visibility. Empty unknown and empty complete are different, and
multiple boundaries are never merged into global completeness.

## Phase 4 evaluation boundary

`UserIntentEnvelope` and `SecurityContext` have no public initializer and require
matching host evidence. Structured intent is exact-request or exact-definition
bounded, with nonempty intended capabilities/resources, explicit validity, and
renewal. There is no wildcard or semantic intent path.

`EvaluationInput` is the complete immutable output of Phase 4. It rechecks exact
canonical request/lookup, subject, tenant, session, intent, requested scope,
provenance, influence, attestation, renewal, and explicit evaluation time. It is
not a `PolicyDecision`, does not allow or deny, and cannot authorize or execute.

## Phase 5 policy decisions

Policy is explicit host-administered configuration, not model output. Publication
rejects invalid, ambiguous, or oversized definitions atomically. Evaluation has
no ambient policy, time, locale, randomness, storage, or network input. Missing or
unknown policy, retired versions, no eligible match, indeterminate evidence, and
scope excess deny. Full-rule precedence is deny > confirmation > allow.

Assurance is exact set membership, not a ranking. Provenance verification does
not imply safe content. Influence completeness remains boundary-local and omitted
boundaries are never inferred complete. Exact capabilities/resources can only be
filtered from Phase 4 upper bounds. `PolicyDecision.allow` is non-authoritative
evidence; Phase 5 issues no authorization or confirmation and performs no action.

## Audit

Audit events describe security transitions without containing secrets or raw prompts by default. Events must support tamper evidence, ordering, correlation, policy/version attribution, and redaction-safe argument commitments. Tamper-evident does not mean tamper-proof; durability and external anchoring are host deployment responsibilities.

## Fail-closed behavior

The following deny or invalidate processing: missing policy; unknown fields or enum values; missing required provenance; unregistered or ambiguous tools; schema mismatch; canonicalization failure; stale definitions; failed confirmation binding; expired authority; replay; duplicate consumption; unverifiable artifacts; and unavailable required secure facilities. There is no silent fallback.

## Assumptions and limits

The architecture assumes:

- The host correctly authenticates subjects and protects its roots of trust.
- Tool definitions and policies are provisioned through an authorized administrative path.
- Executors refuse absent, invalid, expired, mismatched, or consumed authorization.
- Host authority/attestation validator entry points are reachable only from an
  authenticated integration path and never directly from model-controlled code.
- A trusted time source and atomic consumption facility will be selected before Phase 6.

SecureToolKit cannot prevent malicious behavior by a compromised host, executor, policy administrator, build pipeline, or adapter. It reduces blast radius and creates evidence; it does not replace host hardening or operational controls.
