# Host Onboarding Review

- Scope: documentation onboarding only
- Baseline: `21088b2d3680eac0abc1587dc6b9345f77f3610d`
- Protocol semantics changed: no
- Public APIs or implementation changed: no
- Security model or governance changed: no

## Summary

This refinement removes two avoidable barriers for a new developer: the term
“Host” previously appeared before a plain-language definition, and the
contribution guide assigned a protocol-level reading list to every change.

The central onboarding definition is now: **the Host is the user's
application**. One responsibility matrix in the README shows what the Host
must operate and what SecureToolKit constructs or validates. Other entry points
link back to that matrix rather than restating it in competing forms.

Contribution requirements are now proportional to risk. Typo and broken-link
fixes have a short documentation path; normal implementation work has the core
security reading and full validation path; protocol/security changes retain the
complete decision and specification expectations.

## Files changed

| File | Onboarding improvement |
|---|---|
| `README.md` | Defines Host in plain language, adds the responsibility matrix, and defines Authorization, Validation, Consumption, and Execution together |
| `FAQ.md` | Answers “What is the Host?” concisely and links to the central matrix |
| `Examples/README.md` | Explains what Host-owned placeholder values represent and reinforces the boundary before readers enter individual guides |
| `ARCHITECTURE.md` | Maps the onboarding definition to the technical trust-boundary document without creating a new runtime concept |
| `docs/README.md` | Adds direct navigation to the Host responsibility overview |
| `CONTRIBUTING.md` | Separates quick documentation, normal, and protocol/security contribution paths and gives documentation-only validation guidance |
| `HOST_ONBOARDING_REVIEW.md` | Records the scope, changes, remaining friction, and validation outcome |

## Problems addressed

### Host was too abstract

The public entry points now say that Host means the integrating application,
with concrete examples such as a service, desktop app, CLI, or local AI
runtime. It is explicitly not a SecureToolKit server, framework, or hidden
runtime.

### Responsibility ownership was hard to scan

The README matrix covers model calls and parsing, authentication, trusted time,
registry/schema, policy, confirmation, Authorization evidence, Validation,
replay prevention and Consumption, infrastructure facilities, and Execution.
Split responsibilities describe both sides instead of marking a misleading
single owner.

### Security lifecycle terms were easy to conflate

The onboarding definition states that Authorization is evidence, Validation is
a pure check, Consumption is the Host's durable atomic single-use act, and
Execution is the Host-owned side effect. The Examples index uses the same
capitalization and sequence.

Named lifecycle concepts are capitalized in onboarding prose. Ordinary English
uses such as “documentation validation” or “authorization library” remain
lowercase and do not name a controlled protocol artifact or transition.

### CONTRIBUTING imposed protocol-level ceremony on typo fixes

The guide now routes contributors by risk. The quick documentation path is
intentionally small but escalates changes involving security meaning or
lifecycle terminology to the appropriate review path.

## Remaining onboarding issues

- Phase 7 human confirmation is necessarily a multi-stage lifecycle; the
  guided example remains the shortest accurate introduction.
- Example snippets intentionally depend on Host-retained values and are not a
  runnable application. The Examples index states that boundary explicitly.
- The repository contains deep protocol and historical material that can feel
  dense. New readers can remain on the README, FAQ, and Examples learning path
  until they need normative detail.
- A production Host still requires deployment-specific authentication, trusted
  time, durable Consumption, storage, audit, and Execution facilities. This
  documentation can assign those responsibilities but cannot claim they exist.

## Validation

Final validation passed:

- 129 repository Markdown files have valid local links and balanced fences;
- each changed onboarding document has exactly one H1 heading;
- the responsibility matrix contains Authentication, Trusted Time, Policy,
  Authorization evidence, Validation, replay prevention and Consumption,
  Storage, and Execution ownership;
- quick documentation, normal, and protocol/security contribution paths are
  present;
- Host is consistently capitalized in added prose, with lowercase retained only
  in the generated Markdown anchor `#what-is-the-host`;
- Authorization, Validation, Consumption, and Execution use the documented
  lifecycle capitalization in changed onboarding sections;
- the staged scope contains exactly the seven files listed above and no source,
  tests, package, API, protocol, accepted ADR, security model, or governance
  change; and
- cached and unstaged `git diff --check` passed.

No build or test command was run because this change contains documentation
only and modifies no code snippet or generated artifact.
