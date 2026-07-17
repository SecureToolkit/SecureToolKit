# RC0_FINAL_1 Release Evidence

## Status

This document is a non-normative, state-specific evidence record. It does not
define or amend SecureToolKit protocol semantics, establish production
readiness, or resolve an evidence discrepancy by assumption.

## Evidence classifications

- **Confirmed repository evidence** is directly observable from the current
  repository, its local Git object database, checked-in records, or the
  configured remote at the time of this review.
- **Tag annotation claim** is text asserted by an annotated tag. It is not
  independent proof of the claimed validation.
- **Unresolved evidence discrepancy** is a conflict that the available records
  do not resolve.
- **Historical baseline** identifies an earlier repository state and does not
  describe the current documentation worktree.
- **Current documentation baseline** is later documentation-only work whose
  ancestry contains the frozen implementation commit.

## Confirmed repository evidence

| Item | Confirmed value |
|---|---|
| Frozen implementation tag | `RC0_FINAL_1` |
| Local annotated tag object | `fa22f95820d4a82013ea99a07f3133efd9c7f51d` |
| Local peeled implementation commit | `132931a5521468130b63c9baf1b3b9dfc3f9a28b` |
| Configured `nas` remote tag object | `fa22f95820d4a82013ea99a07f3133efd9c7f51d` |
| Configured `nas` remote peeled commit | `132931a5521468130b63c9baf1b3b9dfc3f9a28b` |
| Slice 5B starting HEAD | `120d45d18939a9928e9cf1b30fb8425e35b84291` on `main` |
| Ancestry | The tagged implementation commit is an ancestor of the starting HEAD |
| Difference from tagged implementation | The starting HEAD adds `docs/SECURETOOLKIT_PROTOCOL.md`; it does not change the tagged implementation |
| Static XCTest inventory at Slice 5B start | 407 methods |
| Protocol SHA-256 at Slice 5B start | `5F45726EFBCEA9F3EE6BA0A2231536DB61BAADEDDE783B599A6AB5BEF76C811C` |

The checked-in final assessment records successful Swift 6.0.3 Linux package
inspection, build, 407 normal and verbose XCTest methods, strict formatter lint,
Phase 1–6 structural checks, Markdown and public API documentation checks, and
`git diff --check` for the corrected implementation baseline on 2026-07-17.
This paragraph reports checked-in evidence; Slice 5B did not rerun Swift or
Docker validation because it changes documentation only.

## Tag annotation claim

The `RC0_FINAL_1` annotated tag states: “SecureToolKit RC0 Final 1 — issuedAt
errata validated with 407 tests on Linux and macOS.” The tag object and peeled
commit are confirmed. The Linux-and-macOS sentence is an annotation claim and
is classified separately from independently supported repository evidence.

## Unresolved evidence discrepancy

The tag annotation claims 407 tests passed on Linux and macOS. The checked-in
README, roadmap, Review D, and final assessment instead state that validation of
the corrected current baseline on macOS remained pending. No independent
checked-in report reconciles those statements. Therefore:

- corrected-baseline Linux validation is recorded as confirmed checked-in
  evidence;
- corrected-baseline macOS success is not asserted as established evidence; and
- the discrepancy affects cross-platform release evidence, not the complete
  accepted Phase 1–6 in-memory protocol semantics.

## Historical chronology

| Historical state | Evidence status |
|---|---|
| Phases 0–6 | Accepted architecture and implementation records establish the structural Registry-through-Validation path |
| RC0.1 | Accepted remediation records close Host Authority, typed Resource derivation, exact Schema/Tool continuity, boundary bootstrap, and empty-predicate findings |
| RC0.2 | Accepted remediation records close proposal, role/domain, resource-free, policy-content, Authorization identity, Consumption Binding, freshness, overflow, limits, CI, and documentation findings |
| RC0.2 Linux validation | Checked-in records report 397 normal and verbose XCTest methods passing on Swift 6.0.3 Linux |
| Historical `RC0_FINAL` | The tag predates the issuedAt correction and retains the later-discovered issuance/Validation equality contradiction; it is not a defect-free baseline |
| issuedAt errata | Validation was aligned with ADR-0041's no-earlier-than and bounded-age semantics; ten named lifetime regressions raised the corrected inventory to 407 methods |
| `RC0_FINAL_1` | The annotated tag points to the corrected implementation commit identified above |
| Later protocol documentation | Documentation-only descendants specify the language-independent Phase 1–6 protocol without changing the tagged implementation |

## Semantic status versus release evidence

The Phase 1–6 semantics are complete and the architecture disposition is GO.
Production deployment is NO-GO because the production prerequisites enumerated
in Section 41 of the protocol are absent. Neither the platform-evidence
discrepancy nor this evidence record changes either semantic disposition. Phase
7 has not begun.
