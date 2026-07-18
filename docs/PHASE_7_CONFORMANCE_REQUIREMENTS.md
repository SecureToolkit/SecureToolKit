# Phase 7 Conformance Requirements

- Contract: [Phase 7 Implementation Contract](PHASE_7_IMPLEMENTATION_CONTRACT.md)
- Architecture: [Phase 7 Architecture](PHASE_7_ARCHITECTURE.md)
- Status: Normative Phase 7 v1 conformance profile

## 1. Conformance claim

A Phase 7 v1 implementation is conforming only when it implements the complete
Phase 7 Implementation Contract and passes the complete
[Phase 7 Test Matrix](PHASE_7_TEST_MATRIX.md). Similar API names, matching happy
paths, source compatibility, or use of the Swift reference implementation does
not establish conformance.

Conformance is defined over typed structural values and transition behavior. No
wire-format, portable-artifact, cryptographic, deployment, or production claim
is created.

## 2. Required semantic capabilities

A conforming core MUST provide language-appropriate realizations of these
semantic transitions:

1. derive a Confirmation Requirement from either accepted policy trigger;
2. construct one exact Prospective Authorization Binding;
3. derive exact Presentation Facts;
4. construct one exact Challenge Binding and Challenge;
5. accept restricted Host Presentation Evidence;
6. accept restricted Confirmation Authority Evidence;
7. construct an affirmative Artifact or reject without partial output;
8. validate confirmation purely against independent expectations;
9. produce transient Confirmed Issuance Eligibility;
10. perform confirmed issuance while repeating every frozen issuance check;
11. construct the Phase 7 Authorization before its final Consumption Binding;
12. validate Phase 7 Authorization purely against independent expectations; and
13. return the complete future Consumption Binding and mandatory Host contract
    without performing Consumption or Execution.

The implementation MUST NOT expose an alternate path that omits or reorders a
security transition.

## 3. Phase 7 invariant catalog

Every invariant is normative. The cited negative test group is mandatory.

| ID | Invariant | Required failure behavior | Test group |
|---|---|---|---|
| P7-I001 | Model output cannot construct Requirement, Challenge, evidence, Artifact, Eligibility, or Authorization | Reject or expose no controlled constructor | `P7-AUTHORITY` |
| P7-I002 | Both policy trigger paths derive the same Requirement kind and semantics | Reject any alternate trigger semantics | `P7-TRIGGER` |
| P7-I003 | The original Policy Decision is immutable and unchanged | Reject mutation or synthesized `allow` | `P7-TRIGGER` |
| P7-I004 | Deny and indeterminate state are never confirmable | No Requirement or successor artifact | `P7-TRIGGER` |
| P7-I005 | Confirmation Authority is a distinct Role Authority | Reject authentication-only or wrong-role evidence | `P7-AUTHORITY` |
| P7-I006 | All authority remains in one exact Host domain and common ceiling | Reject parallel boundary, mixed domain, or broader ceiling | `P7-AUTHORITY` |
| P7-I007 | The confirmer is the exact bound subject | Reject subject, tenant, session, or delegation mismatch | `P7-IDENTITY` |
| P7-I008 | Response vocabulary is closed and explicit | Non-affirmative or inferred states produce no Artifact | `P7-RESPONSE` |
| P7-I009 | Challenge Binding contains pre-response state only | Reject prohibited post-response or issued state | `P7-STRUCTURE` |
| P7-I010 | Artifact Binding contains the exact Challenge Binding plus exact post-response state | Reject omission, substitution, or mutation | `P7-STRUCTURE` |
| P7-I011 | Neither pre-issuance binding contains issued Authorization or final Consumption Binding | Controlled construction makes state impossible; malformed fixture rejects | `P7-NONCIRCULAR` |
| P7-I012 | Phase 7 Authorization is constructed before the final binding | No final binding without exact prior Authorization | `P7-NONCIRCULAR` |
| P7-I013 | No Phase 7 value directly or transitively contains itself | Reject cyclic or recursive malformed fixture | `P7-NONCIRCULAR` |
| P7-I014 | Complete structural equality outranks identifiers and canonical bytes | Reject same-ID/different-content and byte-only substitution | `P7-EQUALITY` |
| P7-I015 | Presentation Facts are deterministic controlled derivations | Reject Model labels, unreviewed text, omission, substitution, or truncation | `P7-PRESENTATION` |
| P7-I016 | Presentation Evidence claims every required fact and explicit binary interaction | Reject incomplete or mismatched evidence | `P7-PRESENTATION` |
| P7-I017 | Only explicit authenticated `affirmative` creates an Artifact | Every other state produces no Artifact | `P7-RESPONSE` |
| P7-I018 | Challenge issuance is inclusive and expiry exclusive | Exact issue succeeds; exact expiry rejects response | `P7-TIME` |
| P7-I019 | A timely Artifact survives later Challenge expiry | Do not reject solely for later Challenge expiry | `P7-TIME` |
| P7-I020 | Confirmation has its own inclusive/exclusive validity | Exact confirmation issue succeeds; exact expiry rejects | `P7-TIME` |
| P7-I021 | Challenge and Confirmation durations are bounded separately | Reject zero, excessive, invalid, or overflowing duration | `P7-LIMIT` |
| P7-I022 | Authorization cannot outlive Confirmation or frozen bound inputs | Reject excessive expiry | `P7-TIME` |
| P7-I023 | Frozen maximum evaluation age remains active and inclusive | Exact bound succeeds; beyond bound rejects | `P7-TIME` |
| P7-I024 | Confirmation validation is pure and repeatable | Repeated equal calls are equal and mutate nothing | `P7-PURITY` |
| P7-I025 | Validation does not consume confirmation or Authorization | No reservation, used flag, I/O, or state transition | `P7-PURITY` |
| P7-I026 | Eligibility is non-authoritative and exact-prospective | Reject use for changed or second prospective Authorization | `P7-ELIGIBILITY` |
| P7-I027 | Confirmed issuance repeats every frozen issuance check | Any frozen mismatch rejects without Authorization | `P7-ISSUANCE` |
| P7-I028 | Confirmation satisfies only the exact confirmation precondition | Unsupported or other unsatisfied obligations still reject | `P7-OBLIGATION` |
| P7-I029 | Scope remains exact intersection-only | Broadening and narrowing both reject | `P7-SCOPE` |
| P7-I030 | A changed operation or renewal requires a new Challenge and affirmative response | Reject Artifact reuse | `P7-REPLAY` |
| P7-I031 | Identity values are correlation only | No uniqueness, authenticity, or Consumption inference | `P7-REPLAY` |
| P7-I032 | Final binding contains every exact confirmation value | Reconstruction mismatch rejects Validation | `P7-CONSUMPTION-BINDING` |
| P7-I033 | Atomic Consumption remains a Host contract | Validation may succeed; Execution remains blocked without Consumption | `P7-CONSUMPTION` |
| P7-I034 | Phase 7 provides no Execution | No callable execution behavior or executable payload | `P7-BOUNDARY` |
| P7-I035 | Unknown, duplicate, missing, malformed, or excessive content fails closed | Reject whole transition with stable safe failure | `P7-FAIL-CLOSED` |
| P7-I036 | Errors disclose only closed reason, safe field, and optional public limit | Prohibited data never appears | `P7-PRIVACY` |
| P7-I037 | Versions are exact with no negotiation or fallback | Unknown or cross-family version rejects | `P7-VERSION` |
| P7-I038 | Phase 6 Authorization and validator semantics remain unchanged | Phase 6 rejects confirmation Decisions and Phase 7 artifacts | `P7-COMPATIBILITY` |
| P7-I039 | Phase 7 artifacts cannot be downgraded, upgraded in place, or rewritten | Reject migration or fallback attempt | `P7-COMPATIBILITY` |
| P7-I040 | Production remains NO-GO without frozen production facilities | No production-conformance claim | `P7-BOUNDARY` |

## 4. Controlled-construction conformance

### 4.1 Required controls

An implementation MUST document how its language realizes:

- immutable controlled artifacts;
- restricted constructors for every Section 12 construction class;
- absence of arbitrary public memberwise construction;
- absence of generic decoding into controlled artifacts;
- isolation of test-only malformed-fixture machinery;
- separation of Authentication Authority and Confirmation Authority;
- retained opaque Host Capability Boundary identity;
- independent Validation Context construction; and
- absence of hidden global state, ambient time, callbacks, endpoints, and
  executable behavior.

Swift access modifiers and Rust visibility are implementation choices, not
protocol rules. A conformance report MUST explain the observable guarantee, not
merely name a modifier.

### 4.2 Constructor reachability evidence

The report MUST contain a constructor-reachability inventory for every
controlled artifact. For each artifact it MUST identify:

1. the production constructor path;
2. all callers that can reach it;
3. the independent authority inputs required;
4. why untrusted Model and artifact-only paths cannot reach it; and
5. the negative test proving unauthorized construction fails.

Any uncontrolled constructor, generic “from fields” production path, or
artifact-derived authority path makes the implementation non-conforming.

## 5. Determinism and interoperability

Given equal typed inputs, explicit times, retained Host-domain identity, and
independent expectations, conforming implementations MUST agree on:

- whether each transition succeeds or fails;
- every controlled field on success;
- set normalization and tuple/list ordering;
- exact time-boundary results;
- the first stable failure reason and safe field;
- the complete final Consumption Binding; and
- the absence of partial output.

Cross-language differential vectors MUST cover every artifact, field, boundary,
version, mutation, ordering class, and stable failure reason. The comparison is
over a neutral test-fixture model maintained by the conformance suite; it is not
a production wire format and MUST NOT be accepted as one.

Implementations MAY use different internal storage, algorithms, collection
types, or error types only when the observable results above remain identical.

## 6. Validation Context independence

### 6.1 Confirmation Validation Context

A Host integration MUST document where every expectation is retained before
Artifact validation. At minimum, the Requirement, Prospective Binding,
Challenge Identity, Confirmation Identity, Challenge Binding, Presentation
Evidence, Authority Evidence, Host domain, explicit validation time, and genuine
boundary MUST originate independently of the Artifact being checked.

### 6.2 Phase 7 Authorization Validation Context

A Host integration MUST document where every frozen and Phase 7 expectation is
retained independently of the Authorization and submitted final binding. The
expected final binding MUST NOT be supplied as a trusted expectation; it is
reconstructed.

Blindly copying any expected value from the artifact under validation is
non-conforming even if structural Validation later succeeds.

## 7. Presentation integration conformance

Presentation conformance is limited to controlled-source integrity and minimum
evidence. A conforming integration MUST provide:

- a mapping from every Presentation Facts field to the Host presentation path;
- evidence that no Model or free-form label replaces a controlled fact;
- positive coverage showing every required field was presented;
- negative coverage for omission, substitution, truncation, wrong Challenge,
  wrong subject, wrong Host domain, and non-binary interaction;
- exact response binding to the Challenge Identity and complete Binding; and
- privacy review showing no prohibited raw content entered Presentation Facts,
  evidence, errors, or logs.

This profile does not certify UX quality, comprehension, accessibility,
localization quality, or visual layout.

## 8. Host integration obligations

The Host MUST:

- authenticate the exact subject independently of the Model;
- restrict Confirmation Authority to its fact class;
- explicitly configure any co-location with Authentication Authority while
  preserving semantic separation;
- retain the genuine Host Capability Boundary and common entitlement ceiling;
- supply accurate explicit time without claiming core clock trust;
- construct Validation Contexts independently;
- prevent artifacts from serving as their own trust roots;
- retain and consume the complete final binding in any future Consumption
  facility; and
- keep every protected side effect blocked unless future atomic Consumption
  succeeds.

The Host MUST NOT claim that identifiers, explicit time, in-process controlled
construction, or successful Validation provide cryptographic authenticity,
trusted time, replay prevention, or Consumption.

## 9. Required conformance evidence

A conformance claim MUST include all of the following:

| Evidence | Minimum content |
|---|---|
| Version inventory | Every Section 3 version family and exact supported token |
| Artifact inventory | Every Section 8 artifact and exact field mapping |
| Constructor inventory | Section 4.2 reachability evidence |
| Limit inventory | Every Section 6 bound and boundary test result |
| Vocabulary inventory | Exact tokens, ordering, and unknown-value tests |
| Equality report | Same-ID substitution, complete mutation, omission, duplicate, and ordering results |
| Time report | Every inclusive/exclusive and maximum-duration boundary |
| Authority report | Domain, role, ceiling, subject, and co-location tests |
| Validation-independence report | Artifact-derived expectation tests for both contexts |
| Differential report | Swift/Rust neutral-vector agreement when both implementations exist |
| Privacy report | Error, presentation, identifier, and controlled-evidence leakage tests |
| Boundary report | Proof of no I/O, clock read, persistence, Consumption, Execution, networking, or cryptography |
| Test traceability | Every P7 invariant and field mapped to named tests |

Missing evidence makes the claim incomplete; it does not create a weaker
conformance level.

## 10. Non-conforming behaviors

Any of the following makes a Phase 7 v1 claim non-conforming:

- accepting an unknown field, token, or version;
- defaulting a missing value;
- coercing or repairing a value;
- inferring affirmation;
- deriving Confirmation Authority from authentication;
- accepting a parallel Host boundary or descriptive-domain equality;
- accepting same-ID/different-content state;
- using canonicalization-v1 bytes as complete equality;
- changing a prospective value after confirmation;
- issuing a Phase 6 Authorization for a confirmation Decision;
- omitting a frozen issuance or Validation check;
- accepting a caller-supplied final-binding expectation instead of
  reconstructing it;
- mutating or consuming during Validation;
- claiming replay prevention from an identity;
- exposing prohibited content in a failure;
- creating a protected side effect; or
- claiming production readiness from this contract.

## 11. Production status

Phase 7 v1 conformance is an architecture and implementation-semantics claim.
It does not satisfy the frozen production prerequisites. Trusted time,
cryptographic authenticity, replay persistence, atomic Consumption, revocation,
audit persistence, Executor binding, and deployment controls remain absent.
Production deployment therefore remains NO-GO.
