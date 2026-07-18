# SecureToolKit Conformance Suite Specification

- Status: Official conformance-suite specification
- Suite semantic version: `1.0.0`
- Fixture schema version: `1`
- Frozen implementation baseline: `RC0_FINAL_1`
- Frozen protocol: `PROTOCOL_PHASE_1_6_FINAL`
- Accepted architecture: `PHASE_7_ARCHITECTURE_FINAL`
- Accepted Phase 7 implementation contract document SHA-256:
  `CFA26D105C9E714FA63003309311F4A4D722B70AB001BF708378454DF8B0F073`

## 1. Purpose and authority

This document specifies the official, language-independent validation corpus for
SecureToolKit implementations. It defines fixture identity, layout, semantics,
execution, classification, and completion. It does not implement a runner,
adapter, test, protocol transition, or reference implementation.

The accepted Phase 7 implementation contract and its frozen predecessors remain
normative for protocol behavior. This suite records expected behavior; it does
not alter that behavior. If a fixture conflicts with a governing contract, the
fixture is defective and MUST NOT be used to weaken an implementation.

The words **MUST**, **MUST NOT**, **SHOULD**, **SHOULD NOT**, and **MAY** are
normative only when capitalized.

The label `PHASE_7_IMPLEMENTATION_CONTRACT` identifies the accepted contract for
this suite. At specification time no Git tag with that name exists. The exact
document checksum above is therefore the controlling content identity. A future
tag MAY record that same content but MUST NOT silently substitute other bytes.

## 2. Scope

The official suite covers:

- every frozen Phase 1–6 invariant and canonicalization-v1 vector;
- every Phase 7 controlled artifact, field, transition, limit, vocabulary,
  equality rule, ordering rule, time boundary, stable failure, and Host
  integration obligation;
- the complete Phase 7 per-field and named matrix;
- regression protection for previously repaired security defects;
- version rejection and compatibility behavior;
- language-independent interoperability comparison; and
- bounded performance sanity intended only to detect nontermination,
  unbounded work, or failure to reject excessive input promptly.

The suite does not certify production readiness, deployment, cryptographic
authenticity, trusted time, persistence, replay prevention, atomic Consumption,
audit, networking, UI quality, or Execution.

## 3. Canonical directory structure

An official suite distribution MUST use exactly this logical layout:

```text
ConformanceSuite/
  SUITE-MANIFEST.json
  schemas/
    fixture-v1.schema.json
    component-v1.schema.json
    result-v1.schema.json
    report-v1.schema.json
  components/
    p1-6-v1/
      <component-id>.json
    p7-v1/
      <component-id>.json
  fixtures/
    p1-6-v1/
      positive/
      negative/
      regression/
      version/
      performance/
    p7-v1/
      positive/
      negative/
      regression/
      interoperability/
      version/
      performance/
  references/
    p1-6-v1/
    p7-v1/
  adapters/
    README.md
  reports/
    .gitignore
```

Within each suite directory, fixtures use
`<artifact-token>/<case-token>.r<revision>.json`. Empty directories are
permitted only before the first accepted corpus release. Generated reports are
never part of the corpus digest. Language adapters live in separate
implementation repositories or beneath `adapters/` and MUST NOT modify fixtures,
components, schemas, references, or expected results.

## 4. Corpus manifest

`SUITE-MANIFEST.json` is a canonical Conformance JSON v1 record containing
exactly these members in this order:

1. `manifestSchemaVersion` — exact string `"1"`;
2. `suiteVersion` — exact canonical semantic version;
3. `protocolProfiles` — exact ordered tuple `["p1-6-v1","p7-v1"]`;
4. `governingArtifacts` — ordered records containing label, Git object when
   available, peeled commit when available, path, and lowercase SHA-256;
5. `files` — every schema, component, fixture, and reference file in unsigned
   UTF-8 path order, each with path, byte count, and lowercase SHA-256;
6. `activeFixtureIDs` — unique fixture IDs in ASCII order;
7. `retiredFixtureIDs` — unique fixture IDs in ASCII order; and
8. `corpusDigest` — lowercase SHA-256 defined below.

The corpus digest input is the LF-joined sequence:

```text
<path> <sha256> <decimal-byte-count>
```

for every entry in `files`, followed by one final LF. Paths use `/`, are
relative to `ConformanceSuite/`, and are sorted by unsigned UTF-8 octets.
`SUITE-MANIFEST.json` and generated reports are excluded from this digest. The
digest is a reproducibility checksum, not cryptographic authenticity or trust.

Unknown, missing, duplicate, reordered, or malformed manifest members reject
the corpus before any fixture executes.

## 5. Conformance JSON v1

Fixture, component, manifest, reference, result, and report files use a
test-only JSON profile. It is not a SecureToolKit protocol wire format.

Canonical file rules are:

- UTF-8 without BOM;
- ASCII code points only in source files;
- exactly one minified JSON value followed by one LF;
- no other insignificant whitespace;
- object members in the schema-declared order;
- duplicate JSON object members forbidden and detected by an
  occurrence-preserving parser;
- unknown or missing members forbidden;
- arrays preserve order and duplicates unless their field definition says
  otherwise;
- no JSON number values; integers and times are canonical decimal strings;
- no exponent, sign on nonnegative values, leading zero except `"0"`, decimal
  point, suffix, or surrounding whitespace;
- Boolean values are JSON `true` and `false`;
- closed variant absence is JSON `null` only where explicitly required;
- strings use printable ASCII; `"` and `\` are escaped as `\"` and `\\`;
- no other escape form is permitted; and
- byte strings are even-length lowercase hexadecimal.

The maximum fixture file is 4,194,304 bytes. The maximum component file is
16,777,216 bytes. These are suite-distribution bounds, not protocol artifact
bounds. Exceeding either rejects corpus loading.

## 6. Fixture identity and canonical naming

### 6.1 Fixture ID

A Fixture ID contains exactly seven dot-separated segments:

```text
stk.cfs.<profile>.<suite>.<artifact>.<case>.r<revision>
```

Each segment is a lowercase ASCII `lower-token(64)`. The total Fixture ID is at
most 256 octets. `revision` is canonical decimal `1...4294967295` with no leading
zero. The closed profiles are `p1-6-v1` and `p7-v1`. The closed suite tokens are:

```text
positive, negative, regression, interoperability, version, performance
```

Phase 7 artifact tokens are:

```text
requirement
prospective-authorization
presentation-facts
challenge-binding
challenge
presentation-evidence
authority-evidence
artifact-binding
artifact
confirmation-validation-context
eligibility
authorization-extension
authorization
consumption-binding
issuance-output
authorization-validation-context
authorization-reference
validation-result
failure
cross-transition
```

Frozen Phase 1–6 artifact tokens retain the terminology in the frozen protocol.

Example:

```text
stk.cfs.p7-v1.negative.challenge-binding.same-id-substitution.r1
```

### 6.2 Path derivation

The example ID above MUST occur at:

```text
fixtures/p7-v1/negative/challenge-binding/same-id-substitution.r1.json
```

The profile, suite, artifact, case, and revision path components MUST equal the
corresponding Fixture ID components. Case-only path distinctions are forbidden.
Two paths MUST NOT resolve to one ID, and two IDs MUST NOT resolve to one path.

### 6.3 Deterministic generated-case suffixes

Parameterized field cases append these exact case suffixes:

```text
eq, sub, mut, omit, dup, ord, bnd, ver, fc
```

The field token precedes the suffix. For example:

```text
challenge-id-sub
```

Field tokens are the ASCII-lowercase hyphenated form of the language-neutral
contract field label. Acronyms are treated as words: `challengeID` becomes
`challenge-id`; `expectedHostAuthorityDomain` becomes
`expected-host-authority-domain`.

## 7. Fixture ownership and lifecycle

### 7.1 Ownership

| Asset | Owner | Permitted change |
|---|---|---|
| Governing protocol meaning | SecureToolKit protocol owner | Accepted protocol process only |
| Fixture schemas and naming | Conformance Suite Board | Versioned suite specification change |
| Expected semantic result | Protocol owner and Conformance Suite Board jointly | New accepted fixture revision only |
| Components and fixtures | Conformance Suite Board | Immutable after acceptance |
| Language adapters | Respective implementation team | Cannot change corpus semantics |
| Generated reports | Report producer | Must identify exact corpus and implementation |
| Reference-result publication | Conformance Suite Board | Only from accepted corpus and reviewed runner |

The fixture `owner` field is exactly `securetoolkit-conformance-board`. An
implementation vendor MUST NOT publish modified fixtures under the official
`stk.cfs` namespace.

### 7.2 Lifecycle

Fixture lifecycle tokens are `draft`, `active`, and `retired`.

- `draft` fixtures are excluded from official runs and corpus claims.
- `active` fixtures are immutable and mandatory for their profile.
- `retired` fixtures remain immutable history and are not executed unless a
  regression manifest explicitly includes them.

An active fixture cannot be edited in place. A correction creates a new revision
and ID. The replaced fixture becomes retired in the same corpus release. A
revision change alone does not imply semantic compatibility.

### 7.3 Suite semantic versioning

Suite versions use canonical SemVer `MAJOR.MINOR.PATCH` with decimal components,
no leading zeros, and no prerelease or build suffix.

- MAJOR changes fixture schema, existing expected semantics, status meaning, or
  compatibility rules.
- MINOR adds active fixtures, profiles, artifact coverage, or report fields that
  do not alter existing fixture meaning.
- PATCH changes non-semantic prose or manifest metadata without changing any
  active fixture, expected result, schema, or comparison rule.

Changing an active fixture's expected outcome, reason, safe field, limit,
equality, ordering, or boundary requires a new fixture revision and at least a
MINOR release; if the old expected semantics were normative, it requires a MAJOR
release or an accepted governing-contract erratum.

## 8. Language-independent typed fixture tree

Fixtures represent protocol values as an occurrence-preserving typed tree. The
tree is test data only and MUST NOT be accepted as a production artifact format.

Every node has one exact `kind` and the corresponding exact member set:

| `kind` | Members after `kind`, in order | Meaning |
|---|---|---|
| `record` | `type`, `fields` | Typed record; `fields` is an occurrence-preserving array |
| `token` | `type`, `value` | Exact closed token |
| `identifier` | `type`, `value` | Exact identifier text |
| `string` | `type`, `value` | Exact printable-ASCII string |
| `integer` | `type`, `domain`, `value` | `domain` is `i64`, `u64`, or `u32`; value is canonical decimal text |
| `time` | `type`, `value` | Explicit epoch seconds as canonical unsigned decimal text |
| `boolean` | `type`, `value` | Exact Boolean |
| `bytes` | `type`, `value` | Exact lowercase hexadecimal octets |
| `tuple` | `type`, `elements` | Ordered, duplicate-significant values |
| `list` | `type`, `elements` | Ordered list with type-defined duplicate behavior |
| `set` | `type`, `elements` | Occurrence-preserving raw set input; validator enforces uniqueness and normalization |
| `optional` | `type`, `state`, `value` | `state` is `present` or `absent`; value is a node or `null` respectively |
| `component` | `type`, `componentID`, `componentDigest` | Exact whole-value component reference |

A record-field occurrence contains exactly `name` and `value`. Malformed
negative fixtures express unknown, duplicate, missing, and reordered protocol
fields through the `fields` array; they MUST NOT use duplicate JSON members.

`type` is an exact language-neutral contract type label. Implementations MUST
map it to their own types without treating their type name as normative.

### 8.1 Transition Input

The fixture `input` field is a Transition Input record containing exactly
`type` and `arguments`. `type` is the exact transition-input label. `arguments`
is an occurrence-preserving array in contract declaration order. Each argument
contains exactly `name`, `source`, and `value`.

`source` is one of:

```text
untrusted
hostInput
controlledPredecessor
independentExpectation
malformedTestOnly
```

`value` is one typed fixture-tree node. Source class is runner metadata and is
not inserted into the protocol value. Duplicate or unknown argument names remain
expressible for negative cases and reject according to fixture expectations.

## 9. Components

A component is a reusable complete typed tree used to avoid copying large frozen
values. A component file contains exactly:

1. `componentSchemaVersion` — `"1"`;
2. `componentID` — Fixture-ID grammar with prefix `stk.cfc` instead of `stk.cfs`;
3. `owner` — `securetoolkit-conformance-board`;
4. `lifecycle` — `draft`, `active`, or `retired`;
5. `protocolProfile` — `p1-6-v1` or `p7-v1`;
6. `value` — one typed fixture-tree node; and
7. `componentDigest` — lowercase SHA-256 of the canonical file with this field
   temporarily set to 64 ASCII zeroes.

Component references MUST match both ID and digest. Components may reference
only components that appear earlier in manifest file order. Resolution depth is
at most 32. Cycles, forward references, missing components, digest mismatches,
or excessive depth reject corpus loading before fixtures run.

Components are exact shared test values, not protocol identities, authority,
portable artifacts, or compatibility shortcuts.

## 10. Fixture record

Every fixture contains exactly these members in order:

| Field | Exact value |
|---|---|
| `fixtureSchemaVersion` | `"1"` |
| `fixtureID` | Canonical Fixture ID |
| `owner` | `securetoolkit-conformance-board` |
| `lifecycle` | `draft`, `active`, or `retired` |
| `suiteVersionIntroduced` | Canonical suite SemVer |
| `protocolProfile` | `p1-6-v1` or `p7-v1` |
| `suite` | One closed suite token |
| `artifact` | Exact artifact token |
| `case` | Exact case token from the path |
| `revision` | Canonical positive u32 decimal string |
| `transition` | One closed transition token |
| `tags` | Unique ASCII-ordered closed or registered tags |
| `input` | One complete Transition Input record from Section 8.1 |
| `expected` | Exact Expected Result record from Section 11 |
| `performance` | Exact Performance Expectation from Section 16 |
| `fixtureDigest` | Lowercase SHA-256 of the canonical file with this field set to 64 ASCII zeroes |

Closed transition tokens are:

```text
frozen-regression
derive-requirement
construct-prospective-authorization
derive-presentation-facts
construct-challenge
construct-presentation-evidence
construct-authority-evidence
construct-artifact
validate-confirmation
issue-authorization
construct-consumption-binding
validate-authorization
compare-equality
normalize-ordering
validate-version
validate-boundary
```

Fixture tags are non-authoritative test selectors. Registered v1 tags are
`field`, `invariant`, `boundary`, `privacy`, `purity`, `compatibility`,
`cross-language`, `performance`, and `historical-regression`. Unknown tags reject
the fixture schema.

## 11. Expected Result record

The `expected` record contains exactly:

| Field | Exact semantics |
|---|---|
| `outcome` | `success` or `failure` |
| `artifactType` | Exact artifact token for success; `none` for failure |
| `artifact` | Complete expected typed tree for success; `null` for failure |
| `failureReason` | Exact stable reason for failure; `null` for success |
| `safeField` | Exact safe-field token or `null` |
| `limit` | Canonical unsigned decimal string only when expected by the stable failure; otherwise `null` |
| `equality` | Exact Equality Expectation record |
| `ordering` | Exact Ordering Expectation record |
| `boundary` | Exact Boundary Expectation record |
| `deterministic` | Always `true` for official fixtures |
| `repeatCount` | Canonical positive u32 decimal string |
| `sideEffects` | Exact token `none` |

Success requires `failureReason`, `safeField`, and `limit` to be `null`.
Failure requires `artifactType = "none"` and `artifact = null`. The reason,
safe-field, and limit presence MUST match the accepted stable-failure contract.

### 11.1 Equality Expectation

The record contains `relation`, `comparisonFixtureID`, and `comparisonPath`.
`relation` is `equal`, `notEqual`, or `notApplicable`. The other fields are
`null` only for `notApplicable`; otherwise they identify one active fixture and
one slash-separated typed-tree path. Equality is complete typed structural
equality, never memory, display, identifier-only, or canonical-byte-only
equality.

`comparisonPath` is `/` for the complete observed value. A nested path appends
zero or more exact pairs `/field/<name>/<occurrence>` for record fields or
`/element/<zero-based-index>` for tuple, list, or set members. Occurrence and
index are canonical unsigned decimal strings. Field names use the exact contract
label and cannot contain `/`. Paths are evaluated only after component
resolution; a missing, ambiguous, or excessive path rejects the fixture.

### 11.2 Ordering Expectation

The record contains `behavior` and `values`. `behavior` is:

- `exact` — supplied order is significant and must equal `values`;
- `normalized` — output must equal the exact ordered `values`;
- `rejected` — the supplied order must fail; or
- `notApplicable` — `values` is empty.

`values` is an array of exact typed scalar nodes. Memory iteration order and
language collection order do not count.

### 11.3 Boundary Expectation

The record contains `dimension`, `position`, `value`, `inclusive`, and `limit`.
`position` is `minimum`, `maximum`, `inside`, `below`, `above`,
`inclusiveEndpoint`, `exclusiveEndpoint`, or `notApplicable`. Decimal values are
canonical strings. For `notApplicable`, the other four fields are `null`.

## 12. Positive suites

Positive suites MUST cover every controlled constructor and transition with:

- each accepted confirmation trigger;
- minimum, interior, and maximum valid identifiers, collections, times,
  durations, nesting, and node counts;
- exact same-domain and common-ceiling authority;
- exact subject, tenant, session, and delegation variants;
- zero-Resource and maximum-Resource valid cases;
- every closed token in a valid context;
- normalized sets and significant ordered collections;
- exact Challenge issuance and Confirmation issuance boundaries;
- timely Artifact validation after later Challenge expiry;
- repeated pure Validation;
- confirmed issuance and independently reconstructed final binding; and
- frozen Phase 1–6 compatibility and canonicalization vectors.

A happy-path-only implementation is incomplete.

## 13. Negative suites

Negative suites MUST instantiate every field/family case and every named case in
the accepted Phase 7 test matrix. At minimum they cover:

- unknown, missing, duplicate, malformed, excessive, and cross-family content;
- same-ID/different-content, partial-binding, canonical-byte-only, and
  semantic-equivalence substitution;
- wrong domain, boundary, authority role, ceiling, subject, tenant, session,
  delegation, and independent expectation;
- inferred, absent, unknown, malformed, timed-out, and `nonAffirmative`
  responses;
- presentation omission, substitution, truncation, Model labels, and privacy
  leakage;
- every inclusive, exclusive, zero, maximum, beyond-maximum, ordering,
  underflow, and overflow time case;
- policy, obligation, scope, freshness, renewal, replay, Consumption, and final
  binding mutation;
- artifact-derived trust and Validation-as-Consumption confusion;
- recursion and prohibited post-response/pre-issuance fields; and
- every stable failure reason and deterministic precedence combination.

Every security invariant MUST have at least one named negative fixture.

## 14. Regression suites

Regression suites are immutable named fixtures for previously observed or
plausible defect patterns. They MUST include:

- all accepted Phase 1–6 historical security-remediation fixtures;
- Phase 3 valid generated field and enum-case boundary names;
- exact Tool Definition and Schema continuity despite same IDs and versions;
- parallel Host Capability Boundary rejection;
- empty, duplicate, and oversized policy predicate operands;
- issued-at/evaluation-time errata boundaries;
- Phase 7 non-circular binding construction;
- separation of Authentication and Confirmation Authority;
- explicit closed response behavior;
- Challenge expiry after timely response;
- presentation controlled-source integrity;
- both policy trigger paths; and
- final-binding independent reconstruction.

A regression fixture remains active unless its governing behavior is removed by
an accepted major protocol revision. Implementation refactoring is not a reason
to retire it.

## 15. Version and compatibility suites

Version suites MUST test every typed version family independently:

- exact supported `v1` success;
- absent, zero, malformed, unknown, and future version rejection;
- cross-family `v1` rejection;
- no latest-version selection, fallback, negotiation, downgrade, or upgrade;
- Phase 6 artifact accepted only by its frozen validator;
- Phase 7 artifact rejected by Phase 6 validator;
- Phase 6 artifact not wrapped or reinterpreted as Phase 7;
- Phase 7 artifact not stripped or downgraded to Phase 6; and
- frozen canonicalization-v1 bytes unchanged.

An implementation declaring no support for the fixture profile reports
`UNSUPPORTED_VERSION`. An implementation claiming that profile but reporting
`UNSUPPORTED_VERSION` is not conforming.

## 16. Performance sanity suites

Performance suites are denial-of-service sanity checks, not benchmarks. They
MUST NOT require GPU, network, persistence, trusted time, or actual waiting for
protocol durations. Explicit time values are data.

The Performance Expectation contains exactly `class`, `timeoutMilliseconds`,
`maximumResidentBytes`, and `comparison`. Closed classes are:

| Class | Timeout | Resident-memory ceiling | Required cases |
|---|---:|---:|---|
| `quick` | 1,000 ms | 268,435,456 bytes | Ordinary valid and invalid fixtures |
| `boundary` | 5,000 ms | 536,870,912 bytes | Exact maximum and limit-plus-one fixtures |
| `stress` | 30,000 ms | 1,073,741,824 bytes | Maximum 3,024-node root, maximum frozen components, and 100-repeat purity cases |

`comparison` is `absoluteOnly` or `sameEnvironmentDifferential`. Timings and
memory values are recorded but are not required to be identical across
languages. A same-environment differential run additionally reports ratios but
sets no language ranking requirement.

Timeout, process crash, unbounded allocation, or failure to reject a limit-plus-
one fixture within its class budget is `FAIL`. The runner MUST measure monotonic
elapsed duration only for suite operation; protocol code still receives only
explicit fixture time and MUST NOT read the runner clock.

## 17. Execution protocol

An official runner performs these steps exactly:

1. validate manifest syntax, ordering, file list, checksums, and corpus digest;
2. validate every schema, component, fixture, and reference file before loading
   an implementation adapter;
3. reject duplicate IDs, paths, revisions, or manifest entries;
4. resolve components deterministically and reject cycles or mismatches;
5. select every active fixture in ASCII Fixture-ID order;
6. initialize a fresh logical adapter case for each fixture;
7. construct only the explicit typed inputs and independent Host inputs named by
   the fixture;
8. invoke exactly the fixture transition;
9. repeat it `repeatCount` times from equivalent fresh input state;
10. capture the language-neutral observation;
11. compare expected outcome, artifact, failure, equality, ordering, boundary,
    determinism, and absence of side effects;
12. assign one exact reference status;
13. emit one Fixture Result; and
14. aggregate results without retrying a failure under a weaker version or path.

Fixtures MUST NOT share mutable protocol state. Parallel execution is permitted
only when it produces exactly the same results and report ordering as serial
ASCII-ID execution.

## 18. Required suite completeness

For Phase 7 v1, the active corpus MUST contain at least:

- all 1,377 mandatory field/family cases for the 153-field inventory;
- all 234 additional named transition cases currently in the accepted test
  matrix, plus any cases added by a later accepted corpus version;
- all 40 Phase 7 invariants with negative traceability;
- every stable failure reason;
- every closed vocabulary token and unknown-token rejection;
- every version family;
- every deterministic numeric and collection boundary;
- every frozen Phase 1–6 regression and canonicalization vector; and
- the cross-language and performance fixtures required by this specification.

The manifest MUST contain a machine-checkable traceability index from fixture ID
to contract section, field, invariant, transition, boundary, version family, and
stable reason. Missing traceability is an incomplete corpus.

## 19. Reference statuses and completion

The exact per-fixture and aggregate statuses are defined in
[CONFORMANCE_REPORT_FORMAT.md](CONFORMANCE_REPORT_FORMAT.md). Cross-language
comparison is defined in [INTEROPERABILITY_SPEC.md](INTEROPERABILITY_SPEC.md).

An official Phase 7 v1 conformance claim requires every mandatory fixture to be
present and executed, no `FAIL`, no `SKIPPED`, no `UNSUPPORTED_VERSION`, no
`INCOMPLETE_IMPLEMENTATION`, identical required cross-language observations,
and a final aggregate `PASS`.

READY FOR REFERENCE IMPLEMENTATIONS
