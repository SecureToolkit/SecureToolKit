# GitHub RC1 Repository Preparation

- Scope: repository presentation only
- Baseline reviewed: `2376f025ed586d67d12b794fd0dace77bbe0125f`
- Protocol semantics changed: no
- Public API behavior changed: no
- Phase 8 started: no

> **Historical preparation snapshot.** This document records the repository at
> its stated baseline and is retained for provenance. The current public-launch
> assessment is [GITHUB_LAUNCH_READINESS.md](GITHUB_LAUNCH_READINESS.md).

## Current repository assessment

SecureToolKit already has a strong technical repository foundation:

- conventional Swift Package Manager `Sources/` and `Tests/` layout;
- one dependency-free Swift 6 library product;
- deterministic structural checkers under `Scripts/`;
- Linux and macOS CI definitions;
- an Apache License 2.0 file and accepted license ADR;
- root architecture, security, threat, invariant, API, and vision documents;
- a numbered ADR series;
- phase-specific examples; and
- detailed protocol, conformance, migration, and review records.

The main publication weakness was discoverability. The prior README and
contribution/security entry points described the older Phase 1–6 RC0 state,
even though Phase 7 source is present. Standard public-project documents for
conduct, support, changelog, FAQ, and a root roadmap were absent. The docs index
did not expose the Phase 7 architecture, contracts, test matrix, or conformance
specifications.

The audit covered 120 Markdown files after the preparation additions. No exact
duplicate Markdown files were found. Every existing structural checker and
example file is referenced; none is clearly dead. The local-link audit found no
missing target after the presentation changes, and all Markdown fences are
balanced.

Two untracked documents use multiple H1 headings:
`docs/PHASE_7_RC1_RELEASE.md` and `docs/CONFORMANCE_CORPUS_POLICY.md`. The
untracked candidate corpus README also contains two trailing-whitespace lines.
They were not edited because they belong to unresolved release/conformance
work, not repository presentation.

The worktree was already dirty before this task. It contains nine modified
tracked conformance/Phase 7 documents and untracked conformance, governance,
release, evidence, and independent-audit material. Those files were preserved
exactly and must not be silently included in a documentation-only commit.

## Recommended structure

```text
SecureToolKit/
├── .github/
│   ├── workflows/
│   └── PULL_REQUEST_TEMPLATE.md
├── Sources/SecureToolKitCore/
├── Tests/SecureToolKitTesting/
├── Scripts/
├── Examples/
├── docs/
│   ├── adr/
│   ├── errata/
│   ├── release/
│   ├── security/reviews/
│   ├── README.md
│   └── protocol and conformance specifications
├── README.md
├── LICENSE
├── SECURITY.md
├── CONTRIBUTING.md
├── CODE_OF_CONDUCT.md
├── SUPPORT.md
├── CHANGELOG.md
├── ROADMAP.md
├── FAQ.md
└── Package.swift
```

`ConformanceSuite/` should appear in a public release only under its exact
candidate or approved status. The current local candidate explicitly fails
publication readiness and must not be presented as an approved suite.

The existing capitalized `Examples/` name should remain for RC1. Renaming it to
`examples/` would create broad link churn without improving security or
five-minute discoverability.

## Files to move

No files were moved during this task. Frozen hashes, historical references, and
the dirty worktree make broad moves unsafe.

Recommended after release-state reconciliation:

- Move `PHASE_7_RC1_INDEPENDENT_RELEASE_AUDIT.md` to `docs/release/` if the
  project decides to publish it as release evidence.
- Move the historical `docs/ROADMAP.md` to a dated archive path only after all
  references are updated and its provenance is preserved.
- Place authoritative Phase 7 release evidence under `docs/release/` rather
  than leaving it as an untracked operational tree.

## Files to archive

Nothing is unambiguously safe to archive now.

- `docs/security/reviews/` already acts as a clearly labeled historical archive.
- RC0 migration and remediation records remain useful for pre-1.0 source
  history and should stay indexed.
- Phase 7 planning documents retain frozen hashes and must not be moved merely
  because implementation now exists.
- Candidate conformance and governance records need an authority decision, not
  a presentation-only archive operation.

## Files to create

Created during this preparation:

- `CODE_OF_CONDUCT.md`
- `SUPPORT.md`
- `CHANGELOG.md`
- `ROADMAP.md`
- `FAQ.md`
- `.github/PULL_REQUEST_TEMPLATE.md`
- `GITHUB_RC1_PREPARATION.md`

Recommended after the public repository slug and release process are fixed:

- GitHub issue forms for bugs and documentation defects;
- a verified private-vulnerability-reporting configuration;
- a dynamic CI badge using the actual repository owner/name;
- a version badge only after an immutable public release tag exists; and
- a release checklist tied to the final Git identity and supported platforms.

## Files to merge

No documents were merged.

The root architecture, security model, threat model, invariants, API design,
protocol, ADRs, conformance specifications, release evidence, and independent
audit have different authority and purpose. Combining them would obscure
precedence and historical provenance.

The new root roadmap is the public status summary. The existing
`docs/ROADMAP.md` is explicitly labeled as a historical Phase 1–6 milestone
record rather than being merged or silently rewritten.

## Documentation improvements

Applied:

- Replaced the stale, phase-by-phase root README with a five-minute project
  overview, architecture diagram, features, Quick Start, build/test commands,
  example use case, stability table, documentation map, repository structure,
  roadmap, security, contribution, support, and license links.
- Added static Swift, SwiftPM, and Apache-2.0 badges. Dynamic test and version
  badges were deliberately deferred because the public repository slug and
  release tag are not fixed.
- Updated `CONTRIBUTING.md` for the Phase 7 RC candidate and added exact local
  validation and pull-request expectations.
- Updated `SECURITY.md` with supported-version status, vulnerability-reporting
  guidance, safe report contents, scope, and known Host obligations without
  inventing an email address or response SLA.
- Rebuilt `docs/README.md` as a status-aware navigation index with explicit
  precedence and historical/evidence boundaries.
- Added a historical notice to `docs/ROADMAP.md` instead of rewriting its
  milestone evidence.
- Ignored empty local `.agents/` and `.codex/` work directories to reduce the
  risk of publishing developer-only artifacts.

Not applied because the decision is uncertain or outside presentation scope:

- no protocol, ADR, conformance, governance, release, evidence, source, test,
  package, CI workflow, or structural-checker semantics changed;
- no incomplete candidate corpus was promoted or described as approved;
- no old governance record was deleted;
- no release name, test count, hash, revision, or approval metadata was
  invented;
- no copyright holder was invented; and
- no demo application or Phase 8 work began.

## License review

The repository contains the complete Apache License 2.0 text. ADR-0011 records
the choice. No additional license recommendation is required, and no copyright
holder was added.

## Repository score

### Before preparation: 64/100

Strong source organization, security specifications, CI, examples, and license;
weak first-visit navigation, stale public status, and missing community files.

### After safe presentation changes: 82/100

The repository is substantially easier to understand and contribute to. The
remaining deductions are release-state and governance issues that cannot be
fixed by presentation work.

## GitHub readiness score

### 68/100 — conditionally ready for repository publication, not ready for an approved RC1 release

The source tree can be made public as a pre-1.0 security project if candidate
and non-production status remain prominent. An approved RC1 release should wait
for a clean immutable release state, reconciled conformance governance, a
truthful approval record, verified security-reporting configuration, supported-
platform evidence, and resolution or formal disposition of the independent
release-audit findings.

Repository publication and release approval are separate decisions. This task
improves the former and does not grant the latter.
