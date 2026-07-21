# GitHub Launch Readiness

- Review type: public repository presentation and onboarding
- Baseline: `db67b53ff9d20f60cc1a79bec638aff2cc80b412`
- Branch: `main`
- Review date: 2026-07-21
- Protocol semantics changed: no
- Public API or implementation changed: no
- Phase 8 or Demo Application started: no

## Overall assessment

SecureToolKit has a credible technical foundation for a first public GitHub
appearance: a conventional dependency-free Swift package, explicit security
model, threat model, invariant catalog, numbered ADRs, deterministic tests,
Linux and macOS CI, Apache-2.0 licensing, contribution and disclosure guidance,
and public-API integration examples.

The first-minute and five-minute experience is now substantially clearer. The
README answers what the project is, why it exists, when it is appropriate, what
it does not replace, and where Execution remains. The Examples package gives a
guided route through Policy, Host authority, Authorization, confirmation,
Validation, and adversarial cases.

The exact local worktree must not be published wholesale. Uncommitted
conformance, governance, evidence, audit, and RC1 files do not form one
reproducible release state. In particular, current tracked conformance
specifications still contain `Conformance Suite Board` ownership, while an
untracked governance amendment replaces that assumption with a Repository
Conformance Authority and two-stage candidate publication. An untracked RC1
record declares feature completeness and no known semantic defects despite a
blank approval/date and an independent `NO GO` release audit.

**Repository publication recommendation: CONDITIONAL GO** as a pre-1.0
security project, provided only one reviewed Git commit is published and
candidate/release material is represented truthfully.

**GitHub Release recommendation: NO GO** until the existing RC1 release and
conformance blockers are resolved in one immutable, internally consistent
baseline. Repository visibility and release approval are separate decisions.

## Scores

| Area | Score | Assessment |
|---|---:|---|
| Repository score | 86/100 | Strong layout, license, CI, tests, security records, examples, and conventional SwiftPM structure |
| Documentation score | 90/100 | Excellent depth and improved entry points; release/governance records still conflict |
| Developer onboarding score | 88/100 | Clear use cases, Quick Start, learning order, contribution workflow, and Host-boundary warnings |
| GitHub discoverability score | 74/100 | Strong README copy; repository description, topics, social preview, issue forms, and platform settings remain unconfigured or unverifiable locally |
| Open source readiness score | 78/100 | Community and security policies exist; immutable release state and private reporting route still require closure |
| **Overall** | **83/100** | Ready for careful pre-1.0 publication, not ready for an approved RC1 release |

## Top strengths

- The project has a memorable and technically accurate position: the model
  proposes, SecureToolKit evaluates the security contract, and the Host owns
  Consumption and Execution.
- Trust boundaries, non-goals, deterministic behavior, exact bindings, and
  fail-closed defaults are visible before a reader reaches implementation
  details.
- The core is a normal Swift Package Manager library with no third-party package
  dependencies and no executable product.
- Security documentation is unusually complete for a pre-1.0 project:
  architecture, security model, threat model, invariants, protocol, ADRs,
  remediation history, and disclosure policy are all present.
- Examples use public APIs, explain their non-normative status, and repeatedly
  distinguish Authorization, Validation, Consumption, and Execution.
- CI covers package inspection, build, tests, strict formatting, structural
  checks, Linux Swift 6.0, and macOS Swift 6.
- Contribution, support, conduct, changelog, FAQ, and roadmap entry points exist
  at the repository root.

## Top weaknesses

### 1. The local release state is not reproducible

The review began with nine modified tracked specification files and untracked
conformance, governance, evidence, audit, and RC1 release material. Those files
cannot collectively describe an official release until they are reviewed and
represented by one exact commit.

Two of those untracked drafts are not yet publication-quality Markdown:
`docs/CONFORMANCE_CORPUS_POLICY.md` contains 14 H1 headings and
`docs/PHASE_7_RC1_RELEASE.md` contains 16. They were not reformatted in this
presentation commit because both belong to the unresolved governance/release
worktree and changing them here would mix ownership and scope.

**Launch handling:** publish a reviewed commit, never a filesystem archive of
the current worktree. Do not include unresolved candidate files accidentally.

### 2. Conformance governance wording is inconsistent

Tracked conformance specifications assign ownership to a `Conformance Suite
Board` and the identifier `securetoolkit-conformance-board`. The current
untracked governance amendment states that no such Board exists and assigns the
two-stage candidate/approval process to the Repository Conformance Authority.

**Launch handling:** reconcile the authoritative governance chain before
representing any conformance corpus or result as approved. Candidate status and
null approval metadata must remain explicit until actual promotion.

### 3. RC1 release claims conflict with the independent audit

The untracked RC1 release document declares feature completeness, recommends a
long-term baseline, and says no known protocol-semantic defects remain while
its approval and date are blank. The independent audit concludes `NO GO` and
lists incomplete S14–S16, conformance, governance, reproducibility, and macOS
closure blockers.

**Launch handling:** do not publish the current RC1 record as an approved
release. If the audit and draft release record are made public, label their
status and relationship explicitly.

### 4. GitHub operational settings cannot be verified from Git

Private vulnerability reporting, Discussions, branch protection, required CI,
default labels, social preview, and repository metadata are GitHub settings.
Their presence cannot be inferred from files in this checkout.

**Launch handling:** verify these settings in GitHub before announcement.

### 5. Issue intake is minimally structured

The pull-request template is security-aware, but there are no issue forms for
bugs or documentation defects. Creating forms before the final repository slug
and private disclosure route are known risks embedding invalid links or
misrouting vulnerabilities.

**Launch handling:** add issue forms after the public slug and private security
route are fixed. Keep security vulnerabilities out of ordinary issue forms.

## Public first impression

### First minute

A visitor can identify the project as a deterministic authorization boundary,
see that it is not an agent or executor, understand the Model → SecureToolKit
→ Host → Execution separation, and see the pre-1.0/non-production warning.

### First five minutes

A developer can determine whether the project fits a financial, infrastructure,
healthcare, industrial, enterprise, developer-tool, robotics, or local-AI use
case; compare it with ordinary authorization and model tooling; inspect the
package requirements; and choose a guided example.

### First hour

A security-minded evaluator can follow the documentation precedence, inspect
the frozen Phase 1–6 protocol and Phase 7 contracts, read ADRs and negative
tests, review Host obligations, run the package and structural checks, and
identify the remaining production prerequisites. The primary friction is the
unresolved release/conformance evidence state, not lack of technical detail.

## Recommended improvements

### Required before public announcement

1. Select and verify the exact commit that will be made public.
2. Exclude or reconcile every uncommitted candidate, release, evidence, and
   governance file; do not publish an accidental mixed state.
3. Keep the project labeled pre-1.0 and non-production-ready.
4. Enable and test GitHub private vulnerability reporting.
5. Configure the repository description, topics, and social preview.
6. Verify that CI is required on protected release branches.
7. Confirm the public repository URL before adding remote SwiftPM instructions
   or dynamic badges.

### Required before publishing an RC1 GitHub Release

1. Resolve every blocker in the independent Phase 7 RC1 audit or record an
   evidence-backed disposition through the accepted process.
2. Reconcile conformance ownership and two-stage publication semantics in the
   tracked authoritative record.
3. Publish only complete candidate or approved conformance identities with
   truthful approval metadata.
4. Produce one immutable RC1 record with fixed revision, date, approval,
   platform evidence, and exact Git identity.
5. Do not describe candidate conformance, validation, or implementation
   completeness as production-readiness approval.

### Useful after repository metadata is fixed

- Add issue forms for reproducible bugs and documentation defects.
- Enable Discussions for integration questions if maintainers will monitor it.
- Add `CODEOWNERS` only after maintainership and review ownership are explicit.
- Add funding configuration only if an actual funding destination is approved.
- Add dynamic CI and release badges only after the public owner, repository,
  workflows, and immutable tag naming are stable.

## Repository description

Recommended GitHub description:

> Deterministic Swift authorization and human confirmation between untrusted AI tool proposals and Host-owned execution.

This is concise, searchable, and avoids claiming that SecureToolKit is an agent,
model SDK, executor, or complete production deployment.

## GitHub topics

Recommended topics:

```text
swift
swift-package-manager
authorization
ai-security
llm-security
tool-use
prompt-injection
policy-engine
human-in-the-loop
zero-trust
security-library
deterministic-systems
```

Avoid broad topics such as `agent-framework`, `workflow-engine`, or
`tool-runner`; they misclassify the project.

## Social preview

Recommended primary text:

> SecureToolKit — Deterministic authorization for AI-proposed tool actions.

Recommended supporting line:

> The model proposes. SecureToolKit evaluates. The Host executes.

The graphic should use the same four-stage Model → SecureToolKit → Host →
Execution architecture as the README and should not imply that the library
executes tools.

## Release title

Reserved title after the RC1 blockers are closed:

> SecureToolKit Phase 7 RC1 — Deterministic Authorization for AI Tool Proposals

Do not use this title for the current unapproved draft release state.

## Release text

Recommended draft after release approval:

> SecureToolKit Phase 7 RC1 is a pre-1.0 Swift reference candidate for
> deterministic authorization and human confirmation around AI-proposed tool
> actions. It binds reviewed tool identity, canonical arguments, authenticated
> intent, provenance, Host authority, policy, scope, confirmation, and explicit
> lifetime evidence. Validation is pure and non-consuming. SecureToolKit does
> not call models, store replay state, consume Authorization, or execute tools.
> Production Hosts remain responsible for trusted time, cryptographic
> authenticity where required, durable atomic single use, revocation, audit
> persistence, secrets, operations, and Execution. See the release evidence and
> security policy before evaluating deployment suitability.

The final release text must add the exact tag, commit, supported toolchains,
test evidence, conformance identity/status, known limitations, and migration
notes. None should be inferred from an older baseline.

## Issue labels

Recommended initial label set:

| Label | Purpose |
|---|---|
| `bug` | Reproducible implementation defect |
| `documentation` | Documentation or navigation defect |
| `security-review` | Non-confidential security-hardening discussion; never vulnerability disclosure |
| `needs-triage` | Maintainer classification required |
| `needs-reproduction` | Report lacks a minimal synthetic reproduction |
| `good first issue` | Narrow, low-risk contributor task |
| `help wanted` | Maintainer-approved external help requested |
| `conformance` | Conformance specification or corpus work |
| `host-integration` | Questions or defects at the Host boundary |
| `breaking-change` | Public API or compatibility impact |
| `protocol-change` | Requires explicit protocol-owner review; never ordinary maintenance |
| `blocked` | Waiting on an accepted decision or external prerequisite |

Do not label confidential vulnerability reports in the public issue tracker.

## Good first issues

Suitable examples:

- correct a verified broken link or ambiguous glossary reference;
- improve one explanatory example without changing its public API sequence;
- add synthetic documentation fixtures for Markdown navigation checks;
- clarify platform setup instructions using independently reproduced evidence;
- improve DocC comments for an already-public API without changing semantics.

Every issue should identify prohibited protocol and behavior changes.

## Help wanted issues

Suitable examples:

- independent macOS validation of the exact candidate commit;
- review of public API documentation coverage;
- language-independent review of candidate conformance fixtures after governance
  reconciliation;
- accessibility review of documentation diagrams and terminology; and
- reproducible integration reports from Host applications that keep Consumption
  and Execution outside SecureToolKit.

Do not use `help wanted` to delegate release approval, protocol ownership, or
security-disclosure handling.

## GitHub repository review

| Area | Current repository evidence | Recommendation |
|---|---|---|
| CI | Linux Swift 6.0, macOS Swift 6, strict format, and Phase 1–6 structural jobs are tracked | Require successful jobs for protected release branches |
| Pull requests | Security-aware pull-request template exists | Keep; update only when accepted gates change |
| Issue templates | No issue forms are tracked | Add bug/docs forms after slug and security route are fixed |
| Discussions | No Git file can prove the setting | Enable only with a monitored support expectation |
| Funding | No funding file exists | Leave absent unless a real destination is approved |
| Security | Root security policy exists | Enable and test private vulnerability reporting |
| Code owners | No `CODEOWNERS` file exists | Add only after maintainers and review boundaries are explicit |
| Branch protection | Not represented in the checkout | Require review and CI for release branches/tags through GitHub settings |

## Launch checklist

### Repository content

- [x] README explains the project in first-visitor order.
- [x] Simple Model → SecureToolKit → Host → Execution diagram is present.
- [x] Appropriate and inappropriate use cases are explicit.
- [x] Differences from authorization, agent frameworks, model SDKs, and tool
  runners are explicit.
- [x] Quick Start, repository layout, examples, documentation, roadmap,
  contributing, security, and license are linked.
- [x] Every example explains its problem, flow, threats, mistakes, and related
  documentation.
- [x] License, security policy, support guide, FAQ, changelog, roadmap, Code of
  Conduct, and contribution guide exist.
- [x] No implementation, test, public API, accepted architecture, ADR, or
  protocol semantic change is part of this launch-preparation change.

### GitHub settings

- [ ] Set the repository description.
- [ ] Add reviewed topics.
- [ ] Upload the social preview.
- [ ] Enable and test private vulnerability reporting.
- [ ] Decide whether Discussions will be monitored.
- [ ] Configure required CI and branch protection.
- [ ] Add issue forms after the public slug and security route are fixed.

### Release and governance

- [ ] Select one clean immutable publication commit.
- [ ] Reconcile Conformance Board and Repository Conformance Authority wording.
- [ ] Keep candidate and approved conformance identities distinct.
- [ ] Resolve or formally disposition the independent RC1 audit blockers.
- [ ] Replace RC1 approval/date placeholders with fixed reviewed values.
- [ ] Reproduce required platform validation on the exact release commit.
- [ ] Publish a GitHub Release only after all accepted release gates pass.

## Validation record

The documentation review established:

- all 15 required README sections are present in the requested order;
- all nine example walkthroughs state their problem, flow rationale, threats,
  common mistakes, and related documentation;
- all six guided examples retain architecture and sequence diagrams;
- 128 repository Markdown files have balanced fences and valid local links;
- no exact duplicate Markdown documents were found among those 128 files;
- every principal SecureToolKit type referenced by the examples resolves to a
  public declaration;
- examples contain no `@testable`, `fileprivate`, `internal`, reflection, or
  unsafe-construction access pattern; and
- the two multi-H1 untracked drafts identified above remain excluded from this
  presentation change.

Final scoped diff review and `git diff --check` passed before commit.

Build and test execution is not required for documentation-only edits and would
not validate prose snippets as complete Host applications. Snippets are checked
conceptually against public API declarations instead.
