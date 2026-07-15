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

The host establishes subject identity, session state, assurance level, tenant, delegated authority, trusted time source, and confirmation result. SecureToolKit consumes these facts through explicit interfaces. Model content cannot create or upgrade them.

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

## Audit

Audit events describe security transitions without containing secrets or raw prompts by default. Events must support tamper evidence, ordering, correlation, policy/version attribution, and redaction-safe argument commitments. Tamper-evident does not mean tamper-proof; durability and external anchoring are host deployment responsibilities.

## Fail-closed behavior

The following deny or invalidate processing: missing policy; unknown fields or enum values; missing required provenance; unregistered or ambiguous tools; schema mismatch; canonicalization failure; stale definitions; failed confirmation binding; expired authority; replay; duplicate consumption; unverifiable artifacts; and unavailable required secure facilities. There is no silent fallback.

## Assumptions and limits

The architecture assumes:

- The host correctly authenticates subjects and protects its roots of trust.
- Tool definitions and policies are provisioned through an authorized administrative path.
- Executors refuse absent, invalid, expired, mismatched, or consumed authorization.
- A trusted time source and atomic consumption facility will be selected before Phase 6.

SecureToolKit cannot prevent malicious behavior by a compromised host, executor, policy administrator, build pipeline, or adapter. It reduces blast radius and creates evidence; it does not replace host hardening or operational controls.
