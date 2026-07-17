# SecureToolKit Authorization Protocol

## Phase 1–6 Protocol Specification

### RC0_FINAL_1

SecureToolKit is a language-independent authorization protocol. Swift is not
the protocol. The Swift package is the reference implementation of the protocol
baseline described by this document.

## 1. Status

The Phase 1–6 architecture is frozen at the baseline designated
`RC0_FINAL_1`. The reference implementation provides the structural registry,
schema-validation, canonical-request, authenticated-input, deterministic-policy,
authorization-issuance, and authorization-validation behavior for that
baseline.

The architecture has received an architectural GO. This status is not a
production-readiness or deployment approval. The production profile remains
incomplete because the baseline does not provide cryptographic authenticity,
trusted time, revocation, durable replay prevention, atomic consumption storage,
audit persistence, or executor binding.

Phase 7 has not begun. This document defines no confirmation collection or
approval behavior and no deployment profile. It is developed in bounded slices
and intentionally does not specify the complete protocol.

## 2. Normative language

The key words **MUST**, **MUST NOT**, **SHALL**, **SHALL NOT**, **SHOULD**,
**SHOULD NOT**, and **MAY** in this document are to be interpreted as described
in [RFC 2119](https://www.rfc-editor.org/rfc/rfc2119) and
[RFC 8174](https://www.rfc-editor.org/rfc/rfc8174) when, and only when, they
appear in all capitals.

`MUST` and `SHALL` express an absolute protocol requirement. `MUST NOT` and
`SHALL NOT` express an absolute protocol prohibition. `SHOULD` and `SHOULD NOT`
express requirements for which an implementation can have a valid reason to
deviate only after understanding and accepting the security consequences. `MAY`
expresses an optional protocol behavior.

## 3. Protocol scope

This protocol specifies:

- the trust relationship between model proposals, host-controlled evidence,
  controlled protocol artifacts, and external execution;
- exact, version-bound registry resolution and closed schema validation;
- deterministic construction of a canonical request from validated input;
- binding of a canonical request to authenticated host context, intent,
  provenance, influence, freshness, and authority ceilings;
- deterministic evaluation of an explicit immutable policy snapshot;
- controlled authorization issuance with exact bindings, intersection-only
  scope, explicit freshness, and finite lifetime;
- deterministic structural validation against independently supplied host
  expectations; and
- the requirement for host-controlled atomic single-use consumption before any
  protected side effect.

The protocol does not specify:

- tool execution or an executor implementation;
- cryptographic algorithms, keys, signatures, message authentication, or trust
  stores;
- serialization or a portable authorization-artifact format;
- persistence, replay storage, atomic-consumption storage, or revocation
  infrastructure;
- networking or external-system transport;
- audit-event production, audit storage, anchoring, or recovery;
- deployment topology, operational configuration, or a production profile;
- authentication-provider, trusted-clock, or host-application implementation;
- user interfaces or confirmation presentation and collection; or
- model invocation, planning, memory, tool routing, retries, or agent behavior.

An implementation MUST NOT infer that an omitted facility exists. If a required
security facility is unavailable, processing MUST fail closed rather than use a
weaker substitute.

## 4. Protocol terminology

**Model:** An inference component that can produce a Proposal. A Model and all
of its output are untrusted and carry no authority.

**Proposal:** A model-controlled request naming a tool version and supplying
host-parsed structured arguments. A Proposal is input to validation, not a
decision, intent statement, or grant.

**Host:** The application-controlled security domain that authenticates users,
establishes authority and evidence, provisions registries and policies, supplies
explicit time, performs required consumption, and owns execution.

**Registry:** An immutable, versioned collection that resolves an exact tool
identity and version to one Tool Definition. Missing, ambiguous, stale, or
retired resolution is not authority.

**Tool Definition:** An immutable registered declaration of one exact tool
version, including its complete Schema, lifecycle, maximum capabilities, and
reviewed metadata. It contains no executable behavior and grants no authority.

**Schema:** A closed, versioned, bounded description of accepted structured
arguments and their exact types, including reviewed Resource-bearing fields.
Unknown fields, types, versions, and ambiguous values are invalid.

**Canonical Request:** The controlled result of complete schema validation. It
binds the exact registry and tool definition, schema, canonicalization version,
validated arguments, argument-derived Resources, and proposal assessment.

**Evaluation Input:** A complete immutable binding of one Canonical Request to
Host Authority, Security Context, Intent, requested scope, Provenance,
Influence, explicit evaluation time, and renewal state. It is not a policy
outcome or authorization.

**Policy Snapshot:** An immutable, explicitly selected, versioned collection of
host-administered policy definitions. It is an evaluation input and is not
ambient or inferred configuration.

**Policy Decision:** The deterministic evidence produced by evaluating one
exact Evaluation Input against one exact Policy Snapshot. Its outcome is deny,
require confirmation, or allow. An allow outcome is not Authorization.

**Authorization:** Controlled immutable structural evidence that an eligible
Policy Decision permitted issuance for one exact subject, request, scope,
policy, host domain, freshness state, lifetime, and future consumption identity.
It is not execution and is not cryptographically authentic in this baseline.

**Validation:** A pure deterministic comparison of Authorization against
independently supplied Host expectations and explicit validation time.
Successful Validation produces structural evidence and a consumption
requirement; it does not consume authority.

**Consumption:** A Host-controlled atomic single-use transition that records one
Authorization as used before a protected side effect. Phase 1–6 requires this
transition but does not implement it.

**Executor:** A Host-controlled component that performs a side effect only after
the Host has completed all required validation and consumption. An Executor is
outside the SecureToolKit trust boundary.

**Replay Identity:** A Host-supplied correlation identifier bound into
Authorization. It is not randomness, uniqueness proof, replay prevention, or
evidence of Consumption.

**Host Authority:** A Host-established immutable ceiling on capabilities and
exact resources within one Host authority domain. It can constrain protocol
processing but cannot expand another authority source.

**Role Authority:** An attenuated Host Authority permitted to establish one
declared class of host fact or administer policy. Role Authorities compose only
within one Host authority domain and one exact entitlement ceiling; composition
does not union authority.

**Host Capability Boundary:** An opaque Host-retained capability identifying one
in-process Host authority domain. It binds controlled evidence and artifacts to
that domain. Possession is privileged; it is not a secret, signature,
cryptographic proof, or process-isolation mechanism.

**Security Context:** Controlled Host evidence binding an authenticated subject,
tenant, session state, assurance classifications, authentication methods,
optional delegation identity, and explicit validity. It contains no credentials
or secrets.

**Intent:** Controlled Host evidence binding an authenticated subject to one
exact request or one exact bounded tool definition, explicit capability and
resource ceilings, validity, session state, and renewal generation. Model text
does not establish Intent.

**Provenance:** Structured evidence describing the source, custody,
transformations, and verification state of information. Missing, unknown,
unverifiable, or model-asserted Provenance is untrusted.

**Influence:** Structured evidence identifying content, systems, or events that
may have shaped a Proposal, including material absent from its final arguments.
Completeness is local to an explicit collection boundary and is never inferred
globally.

**Freshness:** The relationship among explicit evaluation time, issuance time,
renewal state, validity intervals, and any bounded maximum evaluation age. It is
host-supplied time data, not proof of trustworthy time.

**Lifetime:** The finite authorization interval with an inclusive issuance time,
exclusive expiry, explicit maximum duration, and bounds inherited from the
exact input. Issuance time MUST NOT precede bound evaluation time and MAY follow
it only within every applicable freshness obligation.

**Capability:** A closed privilege or protected-effect category. Effective
Capabilities are obtained only by intersection of every required authority
ceiling; unknown or excess capabilities are invalid.

**Resource:** An exact protected-resource identifier originating only from
reviewed typed canonical arguments. An empty Resource set means no resource
authority and never means all resources, missing scope, or wildcard scope.

## 5. Trust domains

### 5.1 Trusted Host

The Host is trusted only for the roles and assumptions explicitly assigned to
it. It establishes authenticated facts, protects the Host Capability Boundary,
supplies registry and policy administration, and owns consumption and execution.
A compromised or dishonest Host is outside the protocol guarantee.

### 5.2 Untrusted Model

The Model, its Proposal, semantic classifications, explanations, claimed
urgency, and claimed approval are untrusted. Model-controlled data MAY cause
denial or escalation. It MUST NOT independently cause authorization.

### 5.3 Controlled protocol artifacts

Controlled protocol artifacts arise only through their defined validation,
evaluation, or issuance transitions. Restricted construction provides
structural provenance within one process; it does not provide cryptographic
authenticity, portability, or protection from a compromised Host.

### 5.4 Host-controlled evidence

Host-controlled evidence represents authenticated context, intent, provenance,
influence completeness, authority, and explicit time supplied through restricted
Host paths. Raw claims are not trusted merely because they are structured.
Evidence MUST satisfy exact role, domain, scope, value, and freshness bindings
before it contributes to a controlled artifact.

### 5.5 Model-controlled input

Model-controlled input includes tool identity candidates, arguments, provenance
claims, influence declarations, and any free text associated with a Proposal.
It MUST be treated as untrusted input and MUST NOT be promoted into Host evidence
through inference or convenience construction.

### 5.6 Execution environment

The execution environment is Host-controlled and outside the SecureToolKit
trust boundary. It is responsible for matching the validated request, enforcing
required preconditions, atomically consuming authority, and performing side
effects. Phase 1–6 defines no Executor implementation.

### 5.7 External systems

External identity providers, storage, clocks, policy distribution, tools,
networks, and protected resources are outside the protocol core. Their outputs
are not trusted unless the Host converts them into exact evidence through an
applicable trusted integration. Registration or trusted transport alone MUST NOT
upgrade arbitrary content.

## 6. High-level protocol pipeline

```text
Model Proposal
      |
      v
Registry
      |
      v
Schema Validation
      |
      v
Canonical Request
      |
      v
Evaluation Input
      |
      v
Policy
      |
      v
Authorization
      |
      v
Validation
      |
      v
Host Consumption
      |
      v
Execution
```

### 6.1 Model Proposal

Purpose: represent a requested tool action as untrusted structured input.
Authority: the Model has no protocol authority and the Proposal grants none.
Failure behavior: malformed, unsupported, or unresolvable proposal content MUST
be rejected and MUST NOT be repaired into another identity or value.

### 6.2 Registry

Purpose: resolve an exact tool identity and version to one immutable Tool
Definition. Authority: Registry content is Host-administered configuration and
defines ceilings, not grants. Failure behavior: missing, ambiguous, stale, or
retired resolution MUST fail closed without fallback to another version.

### 6.3 Schema Validation

Purpose: validate every structured argument against the complete exact Schema.
Authority: validation can reject input but cannot authorize it. Failure
behavior: unknown, duplicate, missing, ambiguous, mistyped, unsupported, or
excessive content MUST reject the whole request without partial output.

### 6.4 Canonical Request

Purpose: preserve one deterministic, version-bound representation of the exact
validated request and its argument-derived Resources. Authority: a Canonical
Request is controlled request evidence, not permission. Failure behavior: if
canonical construction or any exact definition, schema, or assessment binding
fails, no Canonical Request SHALL be produced.

### 6.5 Evaluation Input

Purpose: bind the Canonical Request to exact Host Authority, Security Context,
Intent, requested scope, Provenance, Influence, freshness, and renewal facts.
Authority: only validated Host evidence can contribute authority ceilings; this
stage produces no decision or grant. Failure behavior: any missing, stale,
mixed-domain, mismatched, or excessive fact MUST reject complete input
construction without a partial result.

### 6.6 Policy

Purpose: evaluate every applicable rule from one explicit Policy Snapshot over
one exact Evaluation Input. Authority: policy can preserve or reduce prior
ceilings; it cannot add authority, and an allow outcome remains non-authoritative
decision evidence. Failure behavior: missing or unknown policy, indeterminate
conditions, no eligible match, or scope excess MUST result in denial. Deny takes
precedence over confirmation, which takes precedence over allow.

### 6.7 Authorization

Purpose: issue controlled evidence for one eligible allow decision after exact
binding, obligation, scope, freshness, and lifetime checks. Authority: effective
scope MUST be the intersection of every required ceiling and MUST NOT be
broadened during issuance. Failure behavior: deny or confirmation outcomes,
unsupported obligations, mismatched bindings, invalid scope, or invalid lifetime
MUST prevent issuance.

### 6.8 Validation

Purpose: compare Authorization with independent exact Host expectations and
explicit validation time. Authority: successful Validation confirms structural
agreement only; it grants no execution capability and performs no Consumption.
Failure behavior: any identity, request, policy, scope, lifetime, freshness,
replay, consumption, or Host-domain mismatch MUST invalidate the artifact.

### 6.9 Host Consumption

Purpose: enforce the single-use requirement before a protected side effect.
Authority: Consumption is a Host operation over the complete logical
authorization binding and is not implemented by Phase 1–6. Failure behavior: a
missing, repeated, failed, or indeterminate Consumption MUST prevent Execution.

### 6.10 Execution

Purpose: perform the Host-owned side effect represented by the exact authorized
request. Authority: only the Host execution environment can execute, after its
required verification and atomic Consumption succeed. Failure behavior: absent,
invalid, expired, mismatched, or unconsumed Authorization MUST result in no
protected side effect.

## 7. Protocol principles

### 7.1 Authorization is evidence

Authorization is controlled structural evidence for one exact action. A policy
allow, Proposal, canonical request, validation result, or correlation identifier
is not a substitute for Authorization.

### 7.2 Execution is external

SecureToolKit MUST NOT invoke tools or accept executable behavior into its core
authorization path. Execution remains exclusively Host-owned.

### 7.3 Validation is not Consumption

Validation is pure and repeatable. Repeated successful Validation does not
reserve, mutate, or consume authority and MUST NOT be treated as replay
prevention.

### 7.4 Authority only decreases

Every stage MUST preserve or narrow prior authority ceilings. Capabilities and
Resources MUST be intersected, never unioned or inferred into existence.

### 7.5 Unknown is never trusted

Missing, unknown, unverifiable, indeterminate, or model-asserted security state
MUST NOT be treated as trusted or permissive state.

### 7.6 Fail closed

Missing policy, unsupported versions, ambiguous content, failed exact binding,
or unavailable required security facilities MUST deny or invalidate processing.
No stage MAY silently select a weaker path.

### 7.7 Deterministic evaluation

Critical validation, policy, issuance, and validation transitions MUST be
deterministic over complete explicit versioned inputs. They MUST NOT depend on
ambient network state, locale, randomness, unordered iteration, hidden global
state, or an unbound clock.

### 7.8 No hidden authority

Authority-bearing inputs and expectations MUST be explicit. Model output,
display metadata, descriptive text, process-global configuration, and semantic
judgment MUST NOT act as hidden authority sources.

### 7.9 No implicit capability

No capability or resource MAY appear in effective authorization unless it is
present in every required exact ceiling. Empty scope means no authority, never
unrestricted authority.

### 7.10 No ambient trust

Time, policy, registry state, identity, intent, provenance, influence, and Host
authority MUST be supplied and bound explicitly. Transport, registration, or
process location alone MUST NOT establish trust.

### 7.11 Exact binding

Security-relevant identity and content MUST be compared as complete exact state
at each applicable transition. Identifier equality, observationally equivalent
outcomes, and canonicalization version 1 bytes alone are insufficient evidence
of complete protocol equality.

## 8. Authority monotonicity

Authority MUST remain equal or decrease as protocol processing advances. No
transition MAY create authority absent from an applicable prior ceiling.

The effective capability scope is:

```text
tool-definition maximum
  INTERSECTION authenticated Host authority
  INTERSECTION authenticated Intent ceiling
  INTERSECTION explicitly requested capabilities
  INTERSECTION later policy-constrained capabilities
```

The effective Resource scope is:

```text
canonical argument-derived Resources
  INTERSECTION authenticated Host authority
  INTERSECTION authenticated Intent ceiling
  INTERSECTION explicitly requested Resources
  INTERSECTION later policy-constrained Resources
```

The policy terms above denote only later narrowing inputs. This section does not
specify policy evaluation. Neither these equations nor Evaluation Input
construction constitutes Authorization.

Scope composition MUST use intersection, not union or additive composition. It
MUST NOT infer authority, expand wildcards, treat missing state as unrestricted,
or supply default Capabilities or Resources. Empty means exactly no authority.
An unknown or absent required ceiling MUST NOT broaden another ceiling. Every
resulting Capability and Resource MUST occur in every required applicable
ceiling.

A **ceiling** is an immutable upper bound supplied by an authority source. A
**request** is the explicit subset sought for one Evaluation Input. An
**effective scope** is the intersection of all applicable ceilings and the
request. An **authorization grant** is later controlled evidence whose issuance
is outside this slice. A ceiling, request, intersection, or Evaluation Input is
not a grant.

Informally, Registry resolution selects an existing maximum and cannot add to
it. Schema validation rejects invalid meaning and derives Resources only from
reviewed fields. Canonical construction preserves that validated meaning.
Host-evidence validation supplies finite ceilings, and Intent plus explicit
requested scope can only select subsets. Evaluation Input construction rejects
any excess or mismatch. Each Phase 1–4 transition therefore rejects, preserves,
or narrows candidate authority; none can manufacture a new member.

## 9. Registry and tool identity

A Tool Identifier MUST use the exact registered lowercase-ASCII namespace
syntax: two through eight dot-separated segments, each one through 32 bytes,
with a total maximum of 128 bytes. Segments contain lowercase letters, digits,
and interior hyphens and begin and end with an alphanumeric byte. An
implementation MUST NOT trim, fold case, normalize, repair, alias, or accept a
lookalike as the same identifier.

A Tool Version MUST be an exact positive unsigned 64-bit generation. Lookup
MUST require both Tool Identifier and Tool Version. It MUST NOT select a
“latest” version, infer compatibility, fall back to another version, or perform
name-only resolution.

A Registry Snapshot has one exact identity and positive generation and contains
deterministically ordered immutable Tool Definitions. A later Snapshot, even
with observationally similar content, is not automatically the same Snapshot.
Snapshot-bound processing MUST retain the exact selected Snapshot identity and
generation.

A Tool Definition binds its independent definition identity, exact Tool
Identifier and Version, lifecycle, complete Schema identity and content,
reviewed maximum Capabilities, and reviewed metadata. Identifier equality is
insufficient when complete bound definition or Schema content differs. A Tool
Definition MUST NOT contain an endpoint, callback, command, executable closure,
or other execution behavior.

Resource-bearing fields are part of reviewed Schema content. Registry
administration is a trusted Host responsibility and MUST be restricted to an
authorized configuration path. Registry presence does not authorize use.
Definition Capabilities are maxima, not grants. An eligible lifecycle is
required for ordinary resolution but is insufficient for permission.

Resolution MUST fail closed for an unknown Tool Identifier, unknown Tool
Version, retired or otherwise ineligible lifecycle, Snapshot mismatch,
definition substitution, Schema substitution, ambiguous resolution, or any
Registry or Schema limit violation. It MUST return neither a fallback
definition nor a partial Snapshot.

## 10. Closed schema and typed request meaning

The Schema is a finite, closed, versioned tree rooted at an object. Each object
has an exact field set. Every field is explicitly required or optional; optional
absence supplies no default. Additional properties, nullable fields, maps,
references, cycles, unions, polymorphism, floating point, and implicit
conversions are outside the version 1 Schema model.

The accepted value kinds are printable-ASCII string, reviewed Resource
identifier, Boolean, signed 64-bit integer, unsigned 64-bit integer, closed
enumeration, ordered array, and closed object. Null is always rejected. Value
kinds MUST match exactly. Validation MUST NOT coerce, widen, parse a string as a
number, render a number as a string, or convert between signed and unsigned
integer domains.

Object input MUST preserve field occurrences until validation. Duplicate object
fields, unknown fields, and missing required fields MUST reject. Schema fields
are processed in exact deterministic name order, independent of object input
order. Arrays preserve order, permit duplicate elements, and are not sorted.
Enumeration values MUST be exact declared members with no aliases, case folding,
or whitespace repair.

String values are empty or exact printable ASCII bytes `0x20` through `0x7E`,
up to 1,024 bytes. Spaces, including leading and trailing spaces, are preserved.
Non-ASCII text, controls, embedded null, and normalization-dependent forms are
invalid. Field and enumeration names use exact restricted lowercase ASCII and
are at most 64 bytes.

Validation enforces at most 64 object fields, 64 enumeration cases, 64 array
elements, nesting depth eight including the root, 256 Schema nodes, and 65,536
canonical bytes. Bounds are deterministic and inputs MUST NOT be truncated.
Validation is all-or-nothing; no partial Canonical Request may result.

Only a field explicitly reviewed and declared Resource-bearing can produce a
protocol Resource. Arbitrary strings MUST NOT become Resources. Resource values
originate from validated canonical arguments, use restricted exact identifiers,
and are collected into deterministic unique order. Empty derivation means no
Resource authority; it MUST NOT mean wildcard, omitted scope, or unrestricted
access.

Duplicate Resource-bearing object fields reject as duplicate fields. Duplicate
elements in an ordered array remain valid ordered argument data under the
accepted Schema rules; Resource-set derivation does not turn repetition into
additional authority. Ambiguous types or identities fail closed.

## 11. Canonical Request semantics

A Canonical Request binds:

- the exact Registry Snapshot identity and generation;
- the exact Tool Identifier, Tool Version, and complete Tool Definition;
- the exact complete Schema identity and content;
- the canonicalization version;
- the complete validated typed argument structure;
- deterministic canonical bytes;
- exact argument-derived Resources; and
- exact Proposal Assessment continuity.

A Canonical Request is controlled request evidence. It carries no Host
permission, policy outcome, Authorization, or executable behavior. Construction
MUST be all-or-nothing.

Canonicalization version 1 represents values with explicit type tags and
length-delimited content. Multi-byte lengths and integers use network byte
order. Signed integers use their 64-bit two's-complement bit pattern; unsigned
integers use their 64-bit magnitude. Arrays preserve significant order. Object
fields use deterministic Schema order. The representation has no locale,
Unicode-normalization, semantic-normalization, or dynamic-extension dependency.
This document does not add to or redefine that byte format.

**Canonicalization-v1 byte equality does not imply complete Canonical Request
structural equality.**

Version 1 bytes do not alone commit to all complete Tool Definition content,
all complete Schema content, Proposal Assessment, Host Authority, Intent,
Security Context, Provenance, Influence, policy, freshness, lifetime, replay
state, or Authorization. Complete request comparison includes controlled state
outside those bytes, including Proposal Assessment and complete bound
definition/Schema values. No later protocol artifact may treat version 1 bytes
alone as complete protocol equality.

## 12. Proposal Assessment continuity

Proposal Assessment is privacy-minimized controlled Host evidence connecting
one raw Proposal to later request and lineage construction. It distinguishes:

- the raw Proposal identity selected by the untrusted request;
- an independent controlled Proposal Assessment identity;
- the exact expected Provenance record identities;
- the exact expected Influence collection identities; and
- the exact Host authority domain that produced the assessment.

Raw Proposal identity alone is insufficient. Raw model-declared Provenance and
Influence remain untrusted. The Host creates controlled assessment evidence
through a restricted Host path and MUST use correlation identifiers that contain
no raw prompt, document content, argument value, credential, or secret.

One Canonical Request MUST retain the exact assessment for the same Proposal.
Request content associated with proposal A MUST NOT compose with assessment or
lineage evidence for proposal B. Provenance identities and Influence collection
identities MUST equal the expected collections. Missing, changed, cross-domain,
or substituted assessment continuity MUST fail closed.

Identifier equality does not replace complete expected-state comparison where
the protocol binds additional content. Proposal Assessment is outside
canonicalization-v1 bytes but remains part of complete Canonical Request
structural equality.

## 13. Host Capability Boundary

The Host Capability Boundary is an opaque process-local capability identifying
exactly one Host authority domain. Trusted Host code creates and retains it.
Possession is privileged, and untrusted or model-controlled paths MUST NOT be
able to reconstruct or recover an equivalent boundary from public artifact
content or descriptive metadata.

Boundary equality is exact private-domain identity. Independently created
boundaries are not equivalent even when supplied with identical descriptive
inputs. Controlled Host evidence and every composing Role Authority MUST remain
within the same exact boundary domain.

The boundary is not a credential, secret, signature, hardware root, IPC
boundary, cryptographic attestation, or process-isolation mechanism. A
compromised same-process Host is outside the protocol guarantee.

The Host MUST retain the active boundary for as long as dependent controlled
artifacts can be constructed or checked. Loss, replacement, or recreation of a
boundary MUST NOT silently establish an equivalent authority domain. Operations
requiring the original domain MUST fail when that exact boundary is unavailable.

## 14. Host Authority and Role Authority

Host Authority is an immutable entitlement ceiling containing one exact Host
authority domain, a finite nonempty Capability set, a finite exact Resource set,
and declared roles. It constrains protocol processing but does not itself
authorize. Empty Resources mean no Resource authority. A Resource-free Host
Authority cannot support a Resource-bearing request.

Subject, tenant, session, delegation, validity, and renewal constraints are
carried by the controlled Host evidence to which an authority applies. They
MUST match exactly where present and MUST NOT be inferred as implicit expansion
of the entitlement ceiling.

Authority values from different Host domains MUST NOT compose. Where multiple
Role Authorities contribute to one input, they MUST share one exact entitlement
ceiling. Their capabilities and Resources MUST NOT be unioned.

A Role Authority is an attenuation within one Host Capability Boundary. Each
role can establish only its declared class of controlled Host fact. Possession
of one role MUST NOT imply another role, mint a broader boundary, or broaden the
shared ceiling. Authentication, Intent capture, Provenance verification,
Influence collection, delegation, and policy administration are distinct roles.
Policy administration is named here only as a separate authority role; this
slice does not specify policy behavior.

A monolithic trusted-Host profile MAY intentionally retain all required roles.
That is an explicit Host topology choice, not a protocol default or implicit
composition rule.

Mixed boundaries, mismatched entitlement ceilings, unauthorized or missing
roles, scope expansion, role substitution, duplicate conflicting role issuers,
and expired or stale Host evidence MUST fail closed. These structural checks do
not claim process isolation.

## 15. Intent and Security Context binding

Authenticated Intent binds an exact subject, tenant where applicable, exact
session or explicit session independence, optional delegation identity, one
exact Canonical Request or one exact bounded Tool Definition, explicit
Capability and Resource ceilings, a validity interval, and a positive renewal
generation. It MUST NOT be derived authoritatively from model text, semantic
prompt matching, or descriptive display text.

A bounded-tool Intent applies only to its exact Snapshot-bound Tool Definition;
it is not unrestricted Intent. A request-bound Intent MUST NOT be reused for a
different Canonical Request. Intent ceilings can narrow but MUST NOT enlarge the
Tool Definition maximum, Host Authority, or requested scope.

Security Context binds subject, tenant, session state, authentication-method
classifications, assurance classification, optional delegation identity,
explicit validity, and matching controlled Host evidence. It contains no
credential or secret. Assurance values are unordered classifications unless a
later accepted policy explicitly interprets them; matching labels or display
strings do not establish identity continuity.

Host Authority, Intent, Security Context, Canonical Request, Proposal
Assessment, and Evaluation Input MUST preserve exact compatible identity,
domain, target, and scope. Subject, tenant, session, delegation, validity,
renewal, request, or Tool Definition mismatch MUST fail closed. This section
defines no confirmation behavior.

## 16. Provenance and Influence binding

Provenance records source identity, privacy-safe custody evidence, ordered
transformation history, verification state, and exact membership in the
expected record collection for one Proposal Assessment. Custody is represented
only by the exact controlled evidence and transformations recorded for that
source; it MUST NOT be inferred from a label. Provenance contains no raw
content. Missing coverage defaults to unknown; known but unverified and
model-asserted records remain untrusted.

A host-verified classification means only that exact controlled Host evidence
matched the record and permitted transformation lineage. It is not a global
truth, content-safety, or authority claim. Transformations remain ordered and
visible where required. Unsupported semantic transformations MUST NOT receive a
trust upgrade.

Influence records bounded nodes representing content, systems, tools, or events
that may have shaped a Proposal, together with directed parent relationships and
one explicit collection boundary. The structure MUST be deterministic and
acyclic. Duplicate or missing node identities, invalid parent relationships,
cross-boundary edges, cycles, and limit excess reject.

Completeness is exact per collection boundary:

- **unknown** provides no reliable coverage statement;
- **partial** states that some known Influences are represented; and
- **complete** requires exact controlled collector evidence for every Influence
  visible within that boundary.

No boundary implies global completeness. Missing material within a claimed
complete boundary makes the claim inconsistent and MUST reject. Material outside
the boundary remains a residual Host-collection risk rather than being silently
classified complete.

Provenance and Influence collections MUST bind to the same exact Proposal
Assessment, Host authority domain, subject, tenant, and session scope used for
Evaluation Input. Collection substitution, missing expected identities,
inconsistent completeness, or mixed domains MUST fail closed. Controlled lineage
can constrain later processing but grants no authority. This section specifies
no audit storage.

## 17. Evaluation Input construction

Evaluation Input is the complete immutable authority-bearing input to later
policy evaluation. “Authority-bearing” means that it carries authenticated
ceilings and request facts; it is not a Policy Decision, Authorization, or
execution permission.

Evaluation Input binds the exact:

- Canonical Request and Proposal Assessment continuity;
- Registry Snapshot, Tool Definition, and Schema identity and complete content;
- authenticated Host Authority and applicable Role Authorities;
- Security Context and Intent;
- explicitly requested Capabilities and Resources;
- equality of requested Resources and canonical argument-derived Resources;
- Provenance records and coverage;
- Influence graph, collections, and boundary-local completeness;
- explicit evaluation time and all applicable validity intervals;
- Intent renewal generation; and
- Host authority domain.

Construction MUST occur only through the controlled complete-input transition.
All inputs MUST belong to the same exact Host authority domain and preserve
complete exact continuity. Requested scope MUST NOT exceed the Tool Definition,
Host Authority, or Intent ceilings. Required freshness and validity MUST be
rechecked at construction against explicit evaluation time.

Construction MUST be deterministic and enforce all collection and complexity
limits before unbounded work. It MUST NOT read ambient policy, repair semantic
mismatches, return a partial input, issue Authorization, or grant execution
permission. Unknown, absent, stale, excessive, or mismatched required evidence
MUST reject.

| Input fact | Authority source | Required exact binding | Failure result |
|---|---|---|---|
| Canonical Request | Registry and Schema validation | Snapshot, definition, Schema, assessment, arguments, Resources | Reject input construction |
| Proposal Assessment | Restricted Host assessment path | Proposal identity, expected lineage collections, Host domain | Reject assessment continuity |
| Host Authority | Authenticated Host bootstrap | Boundary domain and entitlement ceiling | Reject Host authority |
| Role evidence | Applicable Role Authorities | Role, issuer, common domain, common ceiling, exact fact | Reject attestation composition |
| Security Context | Authentication authority | Subject, tenant, session, delegation, validity | Reject identity or freshness binding |
| Intent | Intent-capture authority | Target, subject, tenant, session, ceilings, validity, renewal | Reject Intent binding |
| Requested Capabilities | Explicit Host request | Subset of definition, Host, and Intent ceilings | Reject Capability scope |
| Requested Resources | Explicit Host request | Exact canonical-derived set and subset of Host and Intent ceilings | Reject Resource scope |
| Provenance | Provenance authority where verified | Assessment, expected records, scope, transformations, Host domain | Reject lineage binding |
| Influence | Influence collector where complete | Assessment, graph, collections, completeness, scope, Host domain | Reject lineage binding |
| Evaluation time | Explicit Host input | Every applicable inclusive/exclusive validity boundary | Reject stale or future evidence |
| Renewal state | Intent-capture evidence and explicit expectation | Exact positive generation | Reject renewal binding |

Evaluation Input carries these authenticated ceilings and exact request facts
into later policy evaluation. It remains neither a policy result nor a grant.

## 18. Slice 2 security properties

| Property | Implemented core guarantee | Host integration obligation |
|---|---|---|
| Exact request identity | Bind and compare the complete controlled request state | Preserve and supply the intended exact request |
| Closed typed request meaning | Reject values outside the closed Schema and its limits | Preserve object-field occurrences and exact scalar domains when parsing |
| Canonical determinism | Produce the accepted deterministic version 1 representation | Supply the same validated typed meaning; do not substitute an external encoding |
| Proposal Assessment continuity | Bind the request and lineage expectations to one exact assessment | Create accurate privacy-safe assessment evidence through restricted paths |
| Same-domain Host authority | Reject mixed or substituted boundary domains | Protect and retain the genuine active boundary |
| Role attenuation | Restrict each role to its declared fact class and common ceiling | Distribute and invoke roles only through authenticated Host paths |
| Explicit authenticated Intent | Bind exact target, identity, scope, validity, and renewal state | Capture and attest actual user Intent outside model-controlled paths |
| Provenance and Influence binding | Enforce expected collections, scope, structure, and boundary-local completeness | Collect accurate privacy-safe lineage and declare collection boundaries honestly |
| Intersection-only scope | Reject scope outside any applicable ceiling | Supply explicit finite ceilings and requests without treating absence as unrestricted |
| Complete Evaluation Input | Construct only the complete exact input or reject | Supply all required controlled evidence and explicit evaluation time |
| No grant before later issuance | Expose no grant or execution permission from this slice | Never treat request, assessment, lineage, or Evaluation Input evidence as execution authority |

These properties establish exact bounded input for later processing. They do not
specify policy evaluation, Authorization issuance or validation, replay storage,
Consumption implementation, execution, confirmation, or deployment.

## 19. Policy Snapshot and administration

A Policy Snapshot is an immutable, explicitly selected, exactly versioned
collection of complete policy content. It is bound to one exact Host authority
domain and is created only through an authorized policy-administration role in
that domain. Policy administration is authority to define bounded policy
content; it is not authority to use or execute a tool.

A Policy Snapshot binds at least:

- its exact snapshot identity and positive generation;
- every complete Policy Definition in deterministic identity and version order;
- every exact rule identity, condition tree, effect, constraint, reason, and
  obligation;
- each policy lifecycle and applicability identity;
- the exact publishing Role Authority and Host authority domain; and
- all applicable per-policy and aggregate deterministic limits.

Initial publication uses generation one. A successor retains prior policy
versions and their complete rule content, uses the same snapshot identity and
exact next generation, and permits only accepted one-way lifecycle transitions.
Old snapshots remain immutable. Retired policy versions remain inspectable but
are ineligible for lookup and evaluation.

Policy selection MUST name the exact Snapshot identity and generation and the
exact Policy identity and generation. It MUST NOT use an ambient singleton,
mutable global configuration, deployment state, Model choice, or an inferred
“current” or “latest” version. Identifier and version equality are insufficient
when complete Snapshot or Policy Definition content differs. Observationally
equivalent rule outcomes do not establish policy equality, and a later Snapshot
with similar content is not automatically the same Snapshot.

Policy content can only preserve or reduce authority. It MUST NOT introduce a
Capability or Resource absent from an applicable prior ceiling.

Publication or selection MUST fail closed for a missing or unknown Snapshot,
wrong generation, missing or unknown Policy version, mixed Host domains,
missing policy-administration role, Snapshot or content substitution, retired
Policy, excessive size or complexity, unsupported structure, invalid lifecycle
transition, or non-successor generation. Publication is all-or-nothing. The
core verifies the structural role and domain binding; authenticating and
restricting the administrative caller remains a Host obligation.

## 20. Policy rule model

The policy vocabulary is closed. A Policy Definition contains one or more
immutable uniquely identified rules in deterministic identity order. Each rule
contains one normalized bounded condition, one effect, one stable reason, an
explicit Capability and Resource constraint for every non-deny effect, and a
bounded set of inert obligations.

Conditions are limited to unordered `all`, unordered `any`, and the accepted
typed predicates below. Empty or duplicate compound children reject. Compound
children are normalized to deterministic order. Nesting is root-inclusive and
finite. Negation, priority, first-match control flow, callbacks, arbitrary field
paths, scripts, regular expressions, semantic Model judgment, network lookup,
ambient external state, and side effects are not supported. Evaluation MUST NOT
mutate either Evaluation Input or Policy Snapshot.

Each predicate produces **matched**, **not matched**, or **indeterminate**.
Within both `all` and `any`, any indeterminate child makes the compound
indeterminate. Otherwise `all` matches only when every child matches, and `any`
matches when at least one child matches. Any indeterminate condition anywhere
in the selected Policy causes global denial.

The accepted condition families are:

| Condition family | Exact Evaluation Input fact and comparison | Indeterminate case | Operand and limit rule |
|---|---|---|---|
| Tool identity | Exact Tool Identifier, Tool Version, or Tool Definition identity equality | None | Exact typed value |
| Registry identity | Exact Registry Snapshot identity and generation equality | None | Exact typed pair |
| Tool classification | Exact lifecycle, risk, side-effect, or reversibility classification equality | None | Closed classification |
| Subject and tenant | Exact subject or tenant equality | None | Exact typed identity |
| Session | Exact session equality, or exact session-independent state | Exact-session comparison when the input is session-independent | Closed session state |
| Delegation | Presence test or exact delegation identity equality | Exact-identity comparison when delegation is absent | Exact optional identity |
| Assurance | Exact membership of the input's one assurance classification in an accepted set | None | Nonempty, unique, at most 6 classifications |
| Authentication methods | Exact method membership or inclusion of every required method | None | Multi-value operand is nonempty, unique, and at most 6 methods |
| Requested Capabilities | Requested set is a subset of the operand, or includes every operand member | None | Nonempty, unique, at most 16 Capabilities |
| Intended Capabilities | Intent ceiling includes every operand member | None | Nonempty, unique, at most 16 Capabilities |
| Requested Resources | Requested set equals one exact singleton Resource, is a subset of the operand, or includes every operand member | None | Multi-value operand is nonempty, unique, and at most 32 exact Resources |
| Provenance coverage | Exact unknown or represented coverage equality | None | Closed coverage classification |
| Provenance source | At least one record has the exact source classification | Coverage is not represented | Closed source classification |
| Provenance trust | Every represented record has a trust classification in the accepted set | Coverage is not represented or the represented record set is empty | Nonempty, unique, at most 3 trust classifications |
| Provenance transformation | At least one record contains the exact transformation | Coverage is not represented | Closed transformation classification |
| Absence of semantic transformation | Every represented record lacks a transformation that prevents trust upgrade | Coverage is not represented | No operand |
| Influence boundary completeness | Exact completeness for one exact collection boundary | The boundary is absent | Exact boundary and closed completeness classification |
| All Influence boundaries complete | Every declared collection is complete | No Influence collection exists | No operand; never implies global completeness |
| Influence kind presence | At least one Influence record has the exact kind | None | Closed kind classification |
| Influence kind absence | No Influence record has the exact kind | No Influence collection exists | Closed kind classification |
| Influence boundary presence | The exact collection boundary exists | None | Exact boundary identity |
| Maximum Influence count | Record count is no greater than the operand | None | Integer from 0 through 64 |
| Evaluation validity | Evaluation time is at or after the exact not-before boundary and before the exact expiry | None | One valid explicit interval |
| Renewal generation | Exact positive renewal-generation equality | None | Exact typed generation |
| Maximum Intent age | Evaluation time minus Intent issue time is no greater than the operand | Evaluation precedes Intent issue time | Inclusive age from 0 through the maximum 64-bit unsigned protocol-time value |
| Maximum Security Context age | Evaluation time minus Security Context issue time is no greater than the operand | Evaluation precedes Context issue time | Inclusive age from 0 through the maximum 64-bit unsigned protocol-time value |

A false comparison is not matched. An indeterminate comparison is never treated
as false for the purpose of recovering an allow path; it causes global denial.
Invalid predicate operands, empty collection operands, duplicates, unsupported
condition forms, or exceeded limits reject publication before evaluation.

The accepted structural limits are 32 Policies per Snapshot, 128 rules per
Policy, 512 rules per Snapshot, 8,192 condition nodes per Snapshot, 64 nodes per
rule, depth 8, 16 compound children, 8 obligations per rule, 128 unique
obligations per Decision, 128 reasons, and 128 matched rule identities. Limits
reject without truncation or partial publication.

## 21. Policy evaluation semantics

Evaluation applies one exact Evaluation Input to one exact Policy Snapshot and
one exactly selected Policy Definition within the same Host authority domain.
The transition is pure and deterministic over those explicit values.

Every rule is evaluated. No matching rule can short-circuit evaluation, and no
early success can hide a later deny or indeterminate condition. Resolution is:

1. any indeterminate condition results in deny;
2. otherwise, any matched deny rule results in deny;
3. otherwise, any matched confirmation rule results in require confirmation;
4. otherwise, an eligible matched allow rule results in allow; and
5. otherwise, the result is deny.

The precedence is therefore:

```text
deny > requireConfirmation > allow
```

Deny is terminal for Authorization eligibility. Require confirmation is not
allow and is not satisfiable in Phase 1–6. Allow is necessary but insufficient
for Authorization. A Policy Decision is deterministic controlled evidence, not
permission to execute.

Every matched non-deny rule contributes an explicit Capability ceiling and
Resource ceiling. Evaluation starts from the requested scope, intersects it
with authenticated Host Authority, and filters it through every matched
non-deny constraint. It MUST NOT union constraints or add a value. A non-deny
outcome is eligible only when every exact requested Capability and Resource
survives. Scope loss produces denial rather than an under-bound non-deny result.

Missing Policy, unknown Policy version, retired Policy, no eligible match,
indeterminate evidence, scope loss, or exceeded Decision limits results in
denial. A mixed Host domain, unsupported Evaluation Input version, or other
structural evaluator misuse rejects the transition without an authoritative
partial Decision. Both forms are fail-closed and make Authorization ineligible.

Decision reasons consist of the stable outcome reason plus the stable reasons
from all matched rules. They are deduplicated and ordered by the closed protocol
reason order. Matched rule identities are unique and sorted. Obligations from
all matched rules are deduplicated and ordered by their closed deterministic
obligation order. If a Decision aggregation limit is exceeded, the result is a
deny Decision with the policy-limit reason, empty constrained scope, and no
obligations.

The complete Policy Decision binds the exact Evaluation Input, complete Policy
Snapshot and selected Policy Definition where present, exact outcome,
constrained Capability and Resource scopes, reasons, matched rules,
obligations, Decision identity and version, and Host authority domain.

## 22. Policy Decision continuity

Complete Policy Decision continuity includes:

- the exact Decision identity and representation version;
- the complete exact Evaluation Input;
- the complete exact Policy Snapshot and selected Policy Definition;
- requested Snapshot and Policy identities and generations;
- the exact outcome;
- exact constrained Capabilities and Resources;
- exact reasons, matched rule identities, and obligations; and
- the exact Host authority domain retained by the controlled values.

Outcome equality alone is insufficient. Allow outcomes from different Policy
Snapshots are not interchangeable. Matching constrained scope with different
reasons, matches, or obligations does not establish equality. Identifier and
version equality does not replace complete content equality. An
observationally similar recomputation does not permit substitution.

Controlled issuance MUST compare exact Decision content and independently
re-evaluate the exact selected Policy against the exact Evaluation Input and
Snapshot. Re-evaluation is defense in depth and does not relax the preceding
structural equality requirement.

Before controlled issuance, a Policy Decision remains non-authoritative because
it has not satisfied issuance eligibility, final exact scope recomputation,
obligation handling, lifetime, replay, consumption, and artifact-construction
requirements. Even an exact allow Decision is not Authorization.

## 23. Authorization issuance eligibility

Controlled issuance requires all of the following:

- one exact controlled Evaluation Input;
- one exact Policy Snapshot and selected complete Policy Definition;
- one exact controlled Policy Decision whose outcome is allow;
- one exact Host authority domain proven by the independently retained Host
  Capability Boundary;
- exact Proposal Assessment continuity through Canonical Request and
  Evaluation Input;
- exact Registry Snapshot, Tool Definition, Schema, canonicalization version,
  typed arguments, and argument-derived Resource continuity;
- exact subject, tenant, session, optional delegation, Intent, Security Context,
  validity, and renewal continuity;
- exact policy identity, generation, complete content, Decision, constrained
  scope, reasons, matches, and obligations;
- complete satisfaction or accepted representation of every supported
  obligation;
- explicit Authorization identity and renewal-bound generation;
- explicit replay and future Consumption identities;
- explicit issuance time, expiry, and requested maximum lifetime; and
- valid freshness and all bound-input validity constraints.

**PolicyDecision.allow is necessary but insufficient for Authorization.**

Issuance MUST NOT trust caller-provided outcome or constrained scope. It MUST
compare the supplied Decision to the exact Evaluation Input and Policy
Snapshot, resolve the exact Policy, re-evaluate it deterministically, resolve
the exact Tool Definition from the exact Registry Snapshot, recheck identity
and request continuity, recompute final scope, process every obligation, and
validate lifetime and freshness. A mismatch rejects without a partial artifact.

Deny and require-confirmation Decisions are ineligible. Phase 1–6 does not
collect confirmation and cannot convert require confirmation into allow.

## 24. Authorization scope derivation

At issuance, effective Authorization Capabilities MUST equal:

```text
Tool Definition maximum
  INTERSECTION authenticated Host Authority
  INTERSECTION authenticated Intent ceiling
  INTERSECTION explicitly requested Capabilities
  INTERSECTION Policy-constrained Capabilities
```

Effective Authorization Resources MUST equal:

```text
canonical argument-derived Resources
  INTERSECTION authenticated Host Authority
  INTERSECTION authenticated Intent ceiling
  INTERSECTION explicitly requested Resources
  INTERSECTION Policy-constrained Resources
```

Issuance MUST recompute both intersections exactly. It MUST NOT use union,
omit a ceiling, infer a grant, expand a wildcard, or allow a caller to select a
different broader or under-bound subset. The issued scope MUST equal the
recomputed scope and the exact constrained scope in the Policy Decision.

Empty Resource scope means exactly no Resource authority. A Resource-bearing
Canonical Request cannot produce Resource-free Authorization, and a
Resource-free request cannot acquire a Resource. The accepted baseline requires
nonempty Capability ceilings for Host Authority, Intent, and requested scope.
An empty Policy Capability constraint permits no Capability, so it denies a
nonempty request; it cannot produce an empty-scope allow Authorization.

## 25. Authorization identity and content

Authorization is complete controlled immutable structural evidence. It binds:

- the exact Authorization identity, representation version, and positive
  renewal-bound generation;
- the exact Host authority domain and Host Authority ceiling;
- exact subject, tenant, session state, and optional delegation;
- the complete Policy Decision, Evaluation Input, Canonical Request, Tool
  Definition, Registry Snapshot, and Policy Snapshot;
- complete Tool Definition, Schema, canonicalization, typed argument, Resource,
  Proposal Assessment, Intent, Security Context, Provenance, and Influence
  continuity through those exact values;
- exact effective Capabilities and Resources;
- exact evaluation time and Intent renewal generation;
- inclusive issuance time, exclusive expiry, and maximum lifetime;
- exact replay identity and its request/identity correlation scope;
- exact future Consumption identity and complete Authorization Consumption
  Binding;
- the mandatory atomic-single-use Host contract; and
- exact reasons and supported obligations retained within the complete Policy
  Decision.

State is not omitted merely because canonicalization-v1 bytes do not represent
it. Materially different Authorization values MUST remain structurally
distinct.

Only the controlled issuer constructs Authorization. No arbitrary public
construction path is conforming. Authorization content is immutable and has no
callback, endpoint, executable behavior, credential, or secret. This baseline
claims neither cryptographic authenticity nor portability. Possession alone is
not permission to execute, and issuance performs no side effect.

## 26. Authorization lifetime and freshness

The protocol uses these explicit time values:

- **evaluation time:** the time bound into Evaluation Input;
- **issuance time:** the inclusive start of Authorization lifetime;
- **expiry time:** the exclusive end of Authorization lifetime;
- **validation time:** the explicit time supplied for one Validation;
- **maximum Authorization lifetime:** the smaller applicable ceiling from the
  Host request and the global 3,600-second bound; and
- **maximum evaluation age:** each positive bounded freshness obligation
  retained by the exact Policy Decision.

All time values are explicit Host inputs. No ambient clock is read, and explicit
time is not trusted time.

Issuance time MUST be at or after evaluation time. It MAY be later when the
difference is within every applicable maximum-evaluation-age obligation. Each
such obligation MUST be positive and no greater than 3,600 seconds. The age
comparison is inclusive: an age exactly equal to the bound is valid. Subtraction
occurs only after verifying that issuance is not earlier than evaluation;
invalid ordering or arithmetic that cannot be represented MUST reject.

Expiry MUST be later than issuance. Authorization duration MUST NOT exceed the
Host-requested maximum or 3,600 seconds. Expiry MUST NOT exceed Intent, Security
Context, or applicable Host-attestation expiry. Issuance is inclusive and expiry
is exclusive. Validation time before issuance or at or after expiry rejects.

ADR-0041 supersedes ADR-0033 only where ADR-0033 required issuance time to equal
evaluation time. That equality rule is historical and MUST NOT be reintroduced.
ADR-0033's finite duration, bound-input expiry, explicit Validation time,
inclusive issuance boundary, and exclusive expiry boundary remain active.
Validation MUST recheck issuance no earlier than evaluation and every retained
maximum-evaluation-age obligation.

This section specifies time representation and deterministic comparison only.
It does not specify a trusted clock, rollback protection, or time attestation.

## 27. Obligation handling

Obligations are inert structured requirements bound into rule, Decision, and
issuance continuity. They are not callbacks and grant no authority. Unknown,
unsupported, removed, substituted, weakened, duplicated, or excessive
obligations prevent conforming publication or issuance.

The accepted Phase 1–6 obligations are:

| Obligation | Issuance treatment |
|---|---|
| Require confirmation | Reject; Phase 7 confirmation collection does not exist |
| Maximum evaluation age | Require a positive value no greater than 3,600 seconds and enforce it at issuance and Validation |
| Require complete Influence boundary | Require the exact named boundary to exist with validated complete status |
| Require single-use Authorization | Bind the mandatory atomic-single-use Host contract; no Consumption is performed |
| Require audit event | Reject because Phase 1–6 cannot prove that an audit event exists |

Obligations MUST remain exactly present through complete Policy Decision,
Authorization, and Validation continuity. Confirmation-related content remains
structurally unresolved and does not define approval behavior. Obligations MUST
NOT depend on hidden runtime code, mutable ambient state, or side effects.

## 28. Replay identity and Consumption Binding

Replay Identity is an explicit bounded Host-supplied correlation identifier. It
is bound into Authorization but is not proof of randomness, uniqueness,
reservation, replay prevention, or Consumption.

The limited replay correlation scope binds the Authorization identity, subject,
tenant, session, optional delegation, and exact Canonical Request. Equal replay
identifiers do not make distinct Authorizations equal.

The complete Authorization Consumption Binding is the logical structural value
a future Host-owned atomic store MUST compare. It contains:

- exact Authorization identity, representation version, and generation;
- the complete Authorization binding, including complete Policy Decision,
  Evaluation Input, Canonical Request, Tool Definition, Host Authority,
  Registry Snapshot, Policy Snapshot, subject, tenant, session, and delegation;
- Proposal Assessment, Intent, Security Context, exact Policy content, and all
  other state transitively retained by those complete values;
- exact effective Capability and Resource scope;
- exact lifetime and freshness, including evaluation time and renewal state;
- exact replay and future Consumption identities; and
- the mandatory atomic-single-use Consumption contract.

Materially different Authorizations MUST remain structurally distinct even when
their descriptive Authorization, replay, or Consumption identifiers are equal.
The Consumption Binding is not a receipt, reservation, uniqueness proof, store
operation, mutation, or evidence that Consumption occurred.

Phase 1–6 implements no durable store and no atomic Consumption transition. A
future Host facility MUST define namespace and collision handling and atomically
reject a second successful Consumption of the complete logical binding. This
section defines neither persistence nor a storage algorithm.

## 29. Authorization Validation Context

Authorization Validation Context is the Host-controlled independent expectation
set for one Validation. It contains:

- independently expected Authorization identity;
- expected Authorization version and renewal-bound generation;
- exact expected Policy Decision and Evaluation Input;
- exact expected Canonical Request and Tool Definition;
- complete expected Registry and Policy Snapshots;
- expected subject, tenant, session, and optional delegation;
- exact expected effective Capabilities and Resources;
- expected issuance time, expiry, and maximum lifetime;
- expected replay and future Consumption identities; and
- an explicit Validation time supplied separately to the Validation transition.

The independently retained Host Capability Boundary is also supplied separately;
it MUST NOT be recovered from Authorization. Exact private-domain identity is
required.

Proposal Assessment, Intent, Security Context, policy content, evaluation time,
freshness obligations, renewal state, and the complete expected Consumption
Binding are determined by the complete independently expected values above. The
accepted baseline does not duplicate them as separate context fields. Validation
reconstructs the complete Consumption Binding from the exact checked
constituents and compares it to the artifact's binding.

Self-consistency is insufficient. A Host that copies expectations blindly from
the artifact under Validation has not supplied independent expectations and is
not conforming. In particular, expected Authorization identity MUST originate
independently from the artifact.

## 30. Authorization validation semantics

Validation is pure deterministic complete structural comparison. It MUST:

- establish that the Evaluation Input and Policy Snapshot remain bound to the
  independently retained Host Capability Boundary;
- compare exact Authorization identity, version, and renewal-bound generation;
- compare exact Policy Decision, Evaluation Input, Canonical Request, Tool
  Definition, Registry Snapshot, Policy Snapshot, subject, tenant, session,
  delegation, effective scope, lifetime, replay identity, and Consumption
  identity against the independent expectations;
- verify complete Proposal Assessment, Schema, Intent, Security Context,
  Provenance, Influence, Host Authority, and policy-content continuity through
  the exact complete bound values;
- resolve the exact Policy and Tool Definition again and deterministically
  re-evaluate the Policy Decision;
- recompute exact intersection-only Capabilities and Resources;
- verify exact freshness and evaluation-time continuity;
- verify issuance time is not earlier than evaluation time;
- recheck every retained maximum-evaluation-age obligation;
- verify finite duration and every bound-input expiry;
- apply inclusive issuance and exclusive expiry at the explicit Validation
  time;
- verify replay correlation scope and the mandatory single-use contract; and
- reconstruct and compare the complete Authorization Consumption Binding.

Invalid ordering is rejected before subtraction. Unsupported versions, invalid
duration, excessive age, stale input, future-invalid state, overflow, or any
mismatch rejects the entire Validation.

Validation has no partial success, repair, normalization, mutation,
reservation, durable replay check, Consumption, or execution. Identical complete
inputs produce identical results. Successful Validation returns controlled
structural evidence, the complete future Consumption Binding, and the mandatory
Host atomic-single-use requirement. It is neither a grant nor replay
protection.

## 31. Issuance-to-validation consistency

Any Authorization validly issued under this contract MUST validate when supplied
with the exact corresponding independent Validation Context, the same Host
Capability Boundary, and an explicit Validation time within its lifetime. Any
mutation or substitution of security-relevant state MUST reject.

| Case | Issuance result | Validation result | Reason |
|---|---|---|---|
| Issuance time equals evaluation time | Succeeds when all other checks pass | Succeeds at or after issuance and before expiry | Equality is a valid no-earlier-than case |
| Later issuance within maximum evaluation age | Succeeds | Succeeds with exact expectations | Later issuance is permitted by ADR-0041 |
| Later issuance at exact maximum-age boundary | Succeeds | Succeeds with exact expectations | Age comparison is inclusive |
| Later issuance beyond maximum age | Rejects | No valid artifact; any substituted artifact rejects | Freshness obligation exceeded |
| Issuance before evaluation | Rejects | No valid artifact; inconsistent state rejects | Issuance MUST NOT precede evaluation |
| Issuance-time mutation | Original issuance can succeed; mutation is not controlled issuance | Rejects | Exact lifetime expectation and complete binding differ |
| Evaluation-time mutation | Substituted input cannot satisfy exact Decision continuity | Rejects | Evaluation Input and freshness continuity differ |
| Freshness-obligation mutation or removal | Substituted Policy/Decision cannot satisfy exact issuance continuity | Rejects | Complete Policy content and Decision differ |
| Validation exactly at issuance | Succeeds | Succeeds | Issuance boundary is inclusive |
| Validation exactly at expiry | Succeeds before the later Validation attempt | Rejects | Expiry boundary is exclusive |
| Repeated identical Validation | One controlled artifact was issued | Every Validation returns the same result | Validation is deterministic and non-consuming |

## 32. Validation result and authority status

A successful Validation result attests only that one controlled Authorization
matched the supplied independent structural expectations at the explicit
Validation time. It carries no executable behavior, performs no Consumption,
reserves no replay identity, proves no uniqueness, establishes no cryptographic
authenticity, and establishes no trusted time. It MUST NOT be reused as implicit
execution permission.

| State | Meaning |
|---|---|
| Valid Authorization | A controlled artifact satisfying complete issuance and current independent Validation preconditions; it remains unconsumed and non-executable |
| Successful Validation | Controlled evidence that the artifact exactly matched independent expectations and explicit time |
| Successful Consumption | A future Host atomic state transition accepting the complete logical binding exactly once; not implemented here |
| Execution | A later Host-owned side effect after every required check and successful Consumption; outside SecureToolKit |

Successful Host atomic Consumption remains mandatory before a protected side
effect. Validation cannot substitute for it.

## 33. Slice 3 failure model

This slice fails closed as follows:

| Failure | Required result |
|---|---|
| Missing Policy Snapshot or Policy | Deny or reject without Authorization eligibility |
| Unknown Policy version or unsupported Policy content | Deny or reject without an authoritative partial Decision |
| Policy-content or Snapshot substitution | Reject exact continuity |
| Mixed Host authority domains | Reject before rule evaluation or issuance |
| Unsupported or indeterminate condition | Reject publication, or deny when evidence is indeterminate |
| No matching eligible allow | Deny |
| Matched deny | Deny regardless of confirmation or allow matches |
| Require-confirmation outcome | No Authorization; Phase 1–6 cannot satisfy it |
| Unsupported, removed, or weakened obligation | Reject publication, issuance, or Validation as applicable |
| Stale Evaluation Input or excessive evaluation age | Reject issuance or Validation |
| Issuance before evaluation, invalid expiry, or excessive lifetime | Reject issuance or Validation |
| Arithmetic overflow or invalid subtraction ordering | Reject before arithmetic is used authoritatively |
| Capability or Resource scope excess or mismatch | Deny or reject; never broaden or return a partial scope |
| Authorization identity mismatch | Reject Validation |
| Request, Proposal Assessment, Tool, Registry, Schema, Intent, or identity substitution | Reject exact continuity |
| Policy or Policy Decision substitution | Reject exact continuity and re-evaluation |
| Capability or Resource substitution | Reject exact recomputation or expectation comparison |
| Replay identity or Consumption identity substitution | Reject Validation |
| Complete Consumption Binding substitution | Reject Validation |
| Validation at or after expiry, or before issuance | Reject Validation |
| Required future atomic Consumption facility absent or unavailable | Structural Validation can succeed, but the Host MUST NOT perform the protected side effect |

No failure MAY return a partial authority-bearing Policy Decision,
Authorization, or Validation result. A deny Decision carries empty constrained
scope. An unavailable future facility never permits a weaker execution path.

## 34. Slice 3 security properties

| Property | Classification | Established meaning |
|---|---|---|
| Immutable exact Policy selection | Implemented core guarantee | Snapshot identity, generation, complete content, lifecycle, and Host domain are exact |
| Deterministic Policy evaluation | Implemented core guarantee | Closed bounded conditions evaluate without ambient state or side effects |
| Deny precedence | Implemented core guarantee | Deny dominates require confirmation, which dominates allow |
| Allow is not Authorization | Implemented core guarantee | Only controlled issuance can construct Authorization |
| Exact policy-content continuity | Implemented core guarantee | Decisions, issuance, and Validation retain and compare complete content |
| Issuer-only Authorization construction | Implemented core guarantee | Public arbitrary construction is unavailable |
| Restriction of issuer access | Host integration obligation | The Host MUST expose issuance only through authenticated control flow |
| Intersection-only issued scope | Implemented core guarantee | Every Capability and Resource remains in every applicable ceiling |
| Explicit freshness and finite lifetime | Implemented core guarantee | Explicit values and bounded comparisons are enforced |
| Trustworthy time and rollback protection | Future Host facility | Explicit time is not trusted time |
| Independently expected Authorization identity | Host integration obligation | The Host MUST source the expected identity independently of the artifact |
| Complete structural Validation | Implemented core guarantee | Every accepted exact binding is compared and key state is recomputed |
| Validation is non-consuming | Implemented core guarantee | Repeated identical Validation remains identical and performs no mutation |
| Replay Identity is correlation only | Implemented core guarantee | It proves no uniqueness, reservation, or replay prevention |
| Complete Authorization Consumption Binding | Implemented core guarantee | The full logical binding is returned for future Host use |
| Atomic single-use Consumption | Future Host facility | A durable atomic store and transition remain required before execution |
| Independent expectation and boundary protection | Host integration obligation | The Host MUST retain the genuine boundary and avoid copying expectations from the artifact |

These properties complete the Phase 1–6 structural path through Authorization
Validation. They do not define confirmation, replay persistence, atomic
Consumption implementation, cryptographic authenticity, trusted time,
revocation, audit persistence, networking, portable artifacts, execution, or a
deployment profile.
