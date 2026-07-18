# SecureToolKit Conformance Report Format

- Report schema version: `1`
- Result schema version: `1`
- Governing suite: [SecureToolKit Conformance Suite](CONFORMANCE_SUITE.md)
- Encoding: Conformance JSON v1

## 1. Purpose

This document defines the exact language-independent reference result and
conformance report records. Reports describe test observations; they are not
Authorization, Validation, Consumption, audit evidence, portable protocol
artifacts, or production approval.

All records use the canonical test-only JSON profile in the suite
specification. Unknown, missing, duplicate, reordered, or malformed report
members reject the report. Report checksums identify bytes for reproducibility;
they do not authenticate the producer.

## 2. Exact reference statuses

Machine values use the underscore forms below. The display labels are exact.

| Machine value | Display label | Exact meaning |
|---|---|---|
| `PASS` | PASS | The fixture executed completely and every semantic, failure, equality, ordering, boundary, determinism, privacy, side-effect, and performance expectation matched. |
| `FAIL` | FAIL | The fixture executed or attempted execution and any expected observation mismatched, or the adapter crashed, timed out, leaked prohibited data, became nondeterministic, produced a side effect, or exceeded the required sanity budget. |
| `SKIPPED` | SKIPPED | The fixture was deliberately not executed because of an explicitly reported runner or environment exclusion. It is never equivalent to PASS. |
| `UNSUPPORTED_VERSION` | UNSUPPORTED VERSION | The implementation declared that the exact required protocol, semantic, representation, fixture-schema, or report-schema version is unsupported before semantic execution. |
| `INCOMPLETE_IMPLEMENTATION` | INCOMPLETE IMPLEMENTATION | The implementation claims the profile but lacks a required artifact, field, transition, validation path, stable failure, or adapter mapping needed to execute the fixture. |

An active mandatory fixture may produce only `PASS` in a successful conformance
claim. Unsupported, incomplete, and skipped results are explicit evidence that
the claim is not complete; they MUST NOT be rewritten as PASS or omitted.

## 3. Closed result reason vocabulary

Each Fixture Result has exactly one reason token:

```text
matchedExpected
semanticMismatch
failureMismatch
equalityMismatch
orderingMismatch
boundaryMismatch
nondeterministic
privacyViolation
sideEffectDetected
timeout
crash
resourceLimitExceeded
operatorExcluded
environmentUnavailable
profileUnsupported
versionUnsupported
transitionMissing
artifactMissing
fieldMissing
adapterIncomplete
corpusInvalid
```

Allowed status/reason combinations are:

| Status | Allowed reasons |
|---|---|
| `PASS` | `matchedExpected` |
| `FAIL` | `semanticMismatch`, `failureMismatch`, `equalityMismatch`, `orderingMismatch`, `boundaryMismatch`, `nondeterministic`, `privacyViolation`, `sideEffectDetected`, `timeout`, `crash`, `resourceLimitExceeded`, `corpusInvalid` |
| `SKIPPED` | `operatorExcluded`, `environmentUnavailable` |
| `UNSUPPORTED_VERSION` | `profileUnsupported`, `versionUnsupported` |
| `INCOMPLETE_IMPLEMENTATION` | `transitionMissing`, `artifactMissing`, `fieldMissing`, `adapterIncomplete` |

The earliest mismatch in this table order is the result reason if multiple
result-level problems occur. Protocol stable-failure precedence remains governed
by the implementation contract and is compared separately.

## 4. Stable protocol failure observation

A Stable Failure record contains exactly:

1. `reason` — one accepted protocol stable-failure token;
2. `safeField` — one accepted safe-field token or `null`; and
3. `limit` — canonical unsigned decimal text only when the reason requires the
   public limit, otherwise `null`.

The record MUST NOT contain a message, stack trace, exception type, source path,
line number, raw rejected value, identifier text, raw prompt, document, tool
output, argument, credential, secret, evidence payload, or free-form diagnostic.

Implementation-specific errors are mapped to this record by the adapter. An
unmapped error is `INCOMPLETE_IMPLEMENTATION/adapterIncomplete`; it is never a
new stable reason.

## 5. Actual Observation record

Every Fixture Result contains one Actual Observation with exactly these fields:

| Field | Exact value |
|---|---|
| `executionState` | `completed`, `notRun`, `crashed`, or `timedOut` |
| `outcome` | `success`, `failure`, or `notProduced` |
| `artifactType` | Exact artifact token or `none` |
| `artifact` | Complete typed fixture tree or `null` |
| `failure` | Stable Failure record or `null` |
| `equality` | `equal`, `notEqual`, or `notApplicable` |
| `ordering` | Exact array of typed scalar nodes, possibly empty |
| `boundaryPosition` | One accepted boundary-position token or `notApplicable` |
| `deterministic` | Boolean for completed repeated execution; otherwise `null` |
| `sideEffects` | `none`, `detected`, or `notObserved` |

Presence rules are exact:

- completed success: `outcome=success`, exact artifact type and artifact,
  `failure=null`;
- completed protocol failure: `outcome=failure`, `artifactType=none`,
  `artifact=null`, exact Stable Failure;
- not run, crashed, or timed out: `outcome=notProduced`, no artifact, no Stable
  Failure, `deterministic=null`, and `sideEffects=notObserved` unless a side
  effect was detected;
- a partial artifact is always a semantic mismatch and MUST still be represented
  in `artifact` so the report proves the violation; and
- the official comparator MUST redact prohibited content before report emission.
  Detection of prohibited content sets `privacyViolation` and replaces the
  offending tree value with the exact safe token `redactedProhibitedContent`.

## 6. Performance Observation record

The record contains exactly:

1. `class` — `quick`, `boundary`, or `stress`;
2. `elapsedNanoseconds` — canonical unsigned decimal text or `null` when not run;
3. `peakResidentBytes` — canonical unsigned decimal text or `null` when not run;
4. `timeoutMilliseconds` — exact expected budget;
5. `maximumResidentBytes` — exact expected budget; and
6. `budgetResult` — `within`, `exceeded`, or `notMeasured`.

Runner measurement does not enter protocol inputs. Timings and memory use are
not compared for equality across languages. An executed official performance
fixture requires `budgetResult=within` for PASS.

## 7. Fixture Result record

A Fixture Result contains exactly these members in order:

| Field | Exact semantics |
|---|---|
| `resultSchemaVersion` | String `"1"` |
| `sequence` | Canonical positive u32 decimal string; ASCII Fixture-ID execution order starting at `"1"` |
| `fixtureID` | Exact Fixture ID |
| `fixtureDigest` | Exact lowercase fixture SHA-256 |
| `implementationID` | Exact implementation identity from the report |
| `status` | One machine status from Section 2 |
| `reason` | One compatible result reason from Section 3 |
| `expected` | Exact Expected Result copied from the fixture |
| `actual` | Exact Actual Observation |
| `performance` | Exact Performance Observation |
| `repeatCountExecuted` | Canonical u32 decimal string |
| `diagnosticTokens` | Unique ASCII-ordered closed diagnostic tokens |
| `resultDigest` | Lowercase SHA-256 with this field set to 64 ASCII zeroes during calculation |

Closed diagnostic tokens are:

```text
none
partialArtifactObserved
unexpectedMutationObserved
unexpectedIOObserved
adapterMappingUnavailable
environmentConstraint
```

`none` MUST be the sole member when no diagnostic applies. Diagnostic tokens are
non-authoritative classifications and contain no free text.

## 8. Reference Result record

The Conformance Suite Board publishes one Reference Result per active fixture at
the mirrored path:

```text
references/<profile>/<suite>/<artifact>/<case>.r<revision>.result.json
```

It contains exactly:

1. `referenceSchemaVersion` — `"1"`;
2. `suiteVersion` — exact suite version;
3. `fixtureID` — exact Fixture ID;
4. `fixtureDigest` — exact fixture digest;
5. `expected` — exact Expected Result;
6. `approvedBy` — `securetoolkit-conformance-board`; and
7. `referenceDigest` — lowercase SHA-256 with this field zeroed during
   calculation.

The fixture Expected Result and Reference Result MUST be structurally equal.
Mismatch makes the corpus invalid. A Reference Result is reviewed protocol
evidence, not output from a privileged implementation and not authority to
change the contract.

## 9. Implementation record

The report's Implementation record contains exactly:

| Field | Constraint |
|---|---|
| `implementationID` | `lower-token(64)` |
| `implementationVersion` | Canonical SemVer |
| `language` | `swift`, `rust`, or `dotnet` for the required reference comparison; other registered languages require a suite MINOR version |
| `languageVersion` | 1–64 printable ASCII octets, excluding quote and backslash |
| `sourceRevision` | 40–64 lowercase hexadecimal octets or `null` |
| `sourceDigest` | 64 lowercase hexadecimal octets |
| `adapterID` | `lower-token(64)` |
| `adapterVersion` | Canonical SemVer |
| `claimedProfiles` | Unique tuple in profile order: `p1-6-v1`, then `p7-v1` |

The adapter is not part of the implementation's protocol authority. It may map
fixtures and observations only; it MUST NOT repair, normalize beyond contract
rules, retry, infer, or replace implementation behavior.

## 10. Environment and runner records

The Environment record contains exactly:

1. `environmentID` — `lower-token(64)`;
2. `operatingSystem` — `linux`, `macos`, or `windows`;
3. `operatingSystemVersion` — bounded printable ASCII;
4. `architecture` — `x86-64`, `aarch64`, or registered suite token;
5. `processorCount` — canonical positive u32 text;
6. `memoryBytes` — canonical positive u64 text;
7. `locale` — exact `C` for official runs; and
8. `timeZone` — exact `UTC` for official runs.

Locale and time zone are runner controls only. Protocol transitions receive
explicit fixture time values.

The Runner record contains exactly:

1. `runnerID` — `securetoolkit-conformance-runner`;
2. `runnerVersion` — canonical SemVer;
3. `runnerSourceDigest` — lowercase SHA-256;
4. `fixtureOrder` — `asciiFixtureID`;
5. `parallelism` — canonical positive u32 text;
6. `networkAccess` — exact `disabled`;
7. `externalPersistence` — exact `disabled`; and
8. `reportEncoding` — `conformance-json-v1`.

## 11. Conformance Report record

One complete report contains exactly these members in order:

| Field | Exact semantics |
|---|---|
| `reportSchemaVersion` | String `"1"` |
| `reportID` | Canonical Report ID |
| `suiteVersion` | Exact suite version |
| `corpusDigest` | Exact manifest corpus digest |
| `governingArtifacts` | Exact manifest governing-artifact tuple |
| `implementation` | Exact Implementation record |
| `environment` | Exact Environment record |
| `runner` | Exact Runner record |
| `selectedFixtureIDs` | Every selected active Fixture ID in ASCII order |
| `results` | Every Fixture Result in sequence order |
| `counts` | Exact Counts record |
| `overallStatus` | One Section 2 machine status |
| `conformanceClaim` | `conforming` or `nonConforming` |
| `reportDigest` | Lowercase SHA-256 with this field zeroed during calculation |

A Report ID contains exactly:

```text
stk.cfr.<suite-version-token>.<implementation-id>.<corpus-prefix>.<run-id>
```

`suite-version-token` is `v<major>-<minor>-<patch>`. `corpus-prefix` is the first
16 lowercase hexadecimal octets of the corpus digest. `run-id` is a Host-supplied
`lower-token(64)` correlation value with no authenticity or uniqueness claim.
The total Report ID is at most 256 octets.

The maximum report file is 268,435,456 bytes. Exceeding it is a runner failure;
results MUST NOT be truncated.

## 12. Counts record

The Counts record contains exactly these canonical u64 decimal strings:

1. `selected`;
2. `executed`;
3. `pass`;
4. `fail`;
5. `skipped`;
6. `unsupportedVersion`;
7. `incompleteImplementation`; and
8. `notRun`.

Required equations are:

```text
selected = number of selectedFixtureIDs = number of results
selected = pass + fail + skipped + unsupportedVersion + incompleteImplementation
executed = pass + fail
notRun = skipped + unsupportedVersion + incompleteImplementation
```

Overflow, disagreement, omitted results, duplicate Fixture IDs, or non-ASCII
result order rejects the report.

## 13. Aggregate status

Overall status is computed, never caller-selected. Apply this precedence:

1. any invalid corpus/report or any `FAIL` result → `FAIL`;
2. otherwise any `INCOMPLETE_IMPLEMENTATION` result →
   `INCOMPLETE_IMPLEMENTATION`;
3. otherwise any `UNSUPPORTED_VERSION` result → `UNSUPPORTED_VERSION`;
4. otherwise any `SKIPPED` result → `SKIPPED`;
5. otherwise, if every selected active fixture is present and `PASS` → `PASS`.

`conformanceClaim` is `conforming` only when overall status is `PASS`, every
active mandatory fixture for every claimed profile was selected, counts are
exact, corpus and report validation succeeded, and required interoperability
comparison succeeded. It is `nonConforming` for every other status.

An implementation MAY publish a truthful unsupported, incomplete, skipped, or
failed report. It MUST NOT call that report conforming.

## 14. Cross-language comparison record

A comparison report contains exactly:

1. `comparisonSchemaVersion` — `"1"`;
2. `suiteVersion`;
3. `corpusDigest`;
4. `profile`;
5. `implementationReports` — exactly one Swift, one Rust, and one .NET report,
   ordered `swift`, `rust`, `dotnet`, each identified by report ID and digest;
6. `fixtureComparisons` — every active fixture in ASCII order;
7. `counts` — compared, identical, mismatched, and unavailable;
8. `overallStatus` — computed using Section 13; and
9. `comparisonDigest` — lowercase SHA-256 with this field zeroed.

Each Fixture Comparison contains fixture ID and, for each pair
`swift-rust`, `swift-dotnet`, and `rust-dotnet`, the exact token `identical`,
`mismatched`, or `unavailable`. Tri-language success requires every pair to be
`identical` for every required fixture.

## 15. Privacy and evidence handling

Official reports MUST contain only sanitized fixture content, controlled typed
observations, stable failures, closed result reasons, and closed diagnostics.
They MUST NOT include raw prompts, production data, credentials, secrets,
external documents, real tool output, stack traces, unrestricted logs, or Host
environment secrets.

Reports SHOULD be generated from synthetic fixtures in an isolated runner.
External runner logs are not conformance evidence and MUST be reviewed and
redacted independently.

## 16. Report validation

A report validator MUST verify, in order:

1. file size and Conformance JSON v1 syntax;
2. exact schema versions;
3. corpus digest and governing artifacts;
4. Report ID derivation;
5. unique ordered selected IDs and results;
6. every fixture and result digest;
7. expected/reference equality;
8. status/reason compatibility;
9. observation presence rules;
10. count equations;
11. aggregate-status recomputation;
12. conformance-claim consistency;
13. privacy restrictions; and
14. report digest.

Validation is pure and does not certify the implementation, authenticate the
report producer, or create protocol authority.
