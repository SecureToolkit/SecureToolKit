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

Phase 7 has not begun. This document defines no confirmation behavior and no
deployment profile. It is the first protocol-document slice and intentionally
does not specify the complete protocol.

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
