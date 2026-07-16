# ADR-0015: Metadata and Capability Authority Boundaries

- **Status:** Accepted for Phase 2
- **Date:** 2026-07-14

## Context

Tool-controlled labels and free-form capability parameters can accidentally become authorization inputs. Phase 2 needs useful classification without implementing the Phase 5 policy and capability model.

## Decision

Separate metadata into typed security classifications, bounded display metadata, and a typed descriptive documentation reference. Security fields are lifecycle, risk, side effect, reversibility, and maximum capability declarations. Display title, safe summary, and documentation reference are explicitly non-authoritative.

Display text is exact bounded printable ASCII with no surrounding spaces. Documentation references are bounded lowercase ASCII identifiers, not URLs. No arbitrary dictionaries, localized policy text, endpoints, commands, or selectors are permitted.

Use a closed five-item capability scaffolding vocabulary. A definition declares 1–16 unique maximum categories. Unknown, empty, duplicate, or excessive declarations reject. Phase 2 defines no capability grant, union, intersection, resource constraint, or authorization behavior.

## Consequences

- Metadata cannot inject arbitrary security-relevant keys or executable locations.
- Future policy can consume closed security classifications without trusting display text.
- Localization remains a host concern outside policy and identity.
- The capability vocabulary is intentionally incomplete and must evolve through reviewed versioned design.
- `ResourceID` has no Phase 2 capability meaning.

## Alternatives considered

- **`[String: String]` metadata:** rejected because unknown keys and authority semantics cannot fail closed.
- **Free-form capability strings:** rejected because unknown privilege categories would be representable.
- **Parameterized resource scopes now:** rejected because they would preempt Phase 5 constraint semantics.
- **Unicode display text in the core:** deferred because Phase 2 has no localization/bidi safety design and display text is not policy input.

## Open questions

- Production capability taxonomy ownership, versioning, and compatibility.
- Resource constraint representation and deterministic intersection in Phase 5.
- Host localization and accessible confirmation rendering without allowing display text to influence authorization.

## RC0.1 amendment

The definition's maximum remains a ceiling, but authorization additionally
requires authenticated host authority, intent, request, and policy membership.
The exact definition, including metadata and lifecycle, is retained from Phase 3
through authorization so same-identity substitution cannot change classification.
