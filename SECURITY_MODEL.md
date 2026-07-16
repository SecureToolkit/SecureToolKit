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

RC0.1 adds one opaque `HostCapabilityBoundary` retained by authenticated host
bootstrap. `HostAuthority` binds that exact in-process identity plus immutable
capability and resource ceilings. Every applicable attestation must carry the
same authority. A parallel boundary with reused descriptive IDs is not equal.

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

An `Authorization` is immutable structural evidence that a specific, versioned
decision permitted one exact action. In Phase 6 it binds:

- authorization and decision identifiers;
- authenticated subject and relevant security-context identity;
- exact registered tool identity and definition version;
- the complete exact canonical request and tool definition;
- the complete exact evaluation input, registry snapshot, policy snapshot, and
  policy decision;
- capabilities intersected across definition, host authority, intent, request,
  and policy;
- resources derived from reviewed typed arguments and intersected across host
  authority, intent, request, and policy;
- explicit issue, expiry, maximum lifetime, evaluation time, and renewal facts;
- replay and future consumption identities bound to subject, tenant, session,
  delegation, and request scope.

Only `AuthorizationIssuer` can construct the artifact through the public API.
An allow decision alone is not authorization. Phase 6 has no cryptographic
protection, trusted clock, or atomic consumption mechanism and makes no claim of
authenticity or enforced single use. `atomicSingleUseRequired` is an explicit host
contract only.

## Canonical binding

Approval and authorization bind to a canonical representation produced only after strict schema validation. Canonicalization must be versioned, deterministic, locale-independent, reject ambiguous numeric or textual forms, and cover the tool identity plus every security-relevant argument. Display rendering is not the canonical representation.

Any change to tool identity, definition, registry snapshot, schema version,
canonicalization version, arguments, subject, tenant, session, delegation,
intent, evaluation input, policy snapshot, decision, capability/resource scope,
lifetime, replay identity, consumption identity, version, or generation
invalidates Phase 6 authorization validation.

Schema identity includes exact schema content. `ToolDefinition` owns that
content, and `CanonicalRequest` retains it plus the exact tool reference.
Authority-relevant resources originate only from `FieldKind.resourceID` nodes;
Phase 4 denies when requested resources do not exactly equal that derived set.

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
bounded, with nonempty intended capabilities and exact intended resources,
including exact empty resources for a genuinely resource-free request, explicit validity, and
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

## Phase 6 authorization

Issuance is a pure fail-closed transformation over exact Phase 4–5 values. It
rejects deny, confirmation, mismatched snapshots or identities, scope divergence,
unsupported obligations, invalid generation, and invalid lifetime. Confirmation
and audit obligations cannot be claimed satisfied by Phase 6.

Validation receives complete expected bindings and explicit time. It can return a
structural reference and single-use requirement, but cannot consume or execute.
Repeated validation is intentionally deterministic and demonstrates why replay
identity without atomic host storage is not replay prevention.

## Audit

Audit events describe security transitions without containing secrets or raw prompts by default. Events must support tamper evidence, ordering, correlation, policy/version attribution, and redaction-safe argument commitments. Tamper-evident does not mean tamper-proof; durability and external anchoring are host deployment responsibilities.

## Fail-closed behavior

The following deny or invalidate processing: missing policy; unknown fields or enum values; missing required provenance; unregistered or ambiguous tools; schema mismatch; canonicalization failure; stale definitions; failed confirmation binding; expired authority; replay; duplicate consumption; unverifiable artifacts; and unavailable required secure facilities. There is no silent fallback.

## Assumptions and limits

The architecture assumes:

- The host correctly authenticates subjects and protects its roots of trust.
- Tool definitions and policies are provisioned through an authorized administrative path.
- Executors refuse absent, invalid, expired, mismatched, or consumed authorization.
- The host creates and retains its exact `HostCapabilityBoundary` in authenticated
  bootstrap code, withholds it from model-controlled and untrusted plugin paths,
  and supplies it independently to issuance and validation.
- Hosts treat Phase 6 explicit time as untrusted unless their integration supplies
  a trustworthy source, and they do not perform side effects until a future atomic
  consumption facility enforces the returned contract.

SecureToolKit cannot prevent malicious behavior by a compromised host, executor, policy administrator, build pipeline, or adapter. It reduces blast radius and creates evidence; it does not replace host hardening or operational controls.

## RC0.2 protocol composition

RC0.2 adds boundary-local proposal assessment continuity, role-specific host
authorities, policy-domain closure, exact policy-content retention, independent
expected authorization identity, explicit bounded evaluation age, and a complete
future consumption binding. Controlled boundary-bearing values strongly retain
the actual `HostCapabilityBoundary`; descriptive IDs are not authority.

Canonicalization v1 bytes remain unchanged and are not a complete protocol
commitment. Complete `CanonicalRequest` equality also includes full
definition/schema content and proposal assessment. Future confirmation, audit,
cryptographic, or portable artifacts must bind a complete versioned envelope or
introduce a new encoding version.

Resource-free tools use exact empty resource ceilings throughout the protocol.
Empty is never missing, wildcard, or all resources. RC0.2 remains a production
`NO-GO` without cryptographic authenticity, trusted time/rollback protection,
durable replay storage and atomic consumption, revocation/current-snapshot
enforcement, tamper-evident audit persistence, executor implementation binding,
distributed recovery, and tool idempotency.
