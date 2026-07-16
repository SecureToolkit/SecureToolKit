# Documentation Map

This index defines the documentation status for the Phase 1–6 RC0 final
baseline. When prose conflicts, use the precedence order below and fail closed.

## Precedence

1. Accepted ADRs, including explicit supersession and amendment notes.
2. Current phase decision records and RC0 remediation contracts.
3. Root normative security and architecture documents.
4. Migration guides and examples.
5. Historical review summaries and milestone notes.

No document can grant authority or override source-level validation. A conflict
between normative records is a release defect, not permission to choose the more
permissive interpretation.

## Current normative documents

- [Architecture](../ARCHITECTURE.md)
- [Security model](../SECURITY_MODEL.md)
- [Threat model](../THREAT_MODEL.md)
- [Security invariants](../SECURITY_INVARIANTS.md)
- [Public API design](../API_DESIGN.md)
- [ADR index](adr/README.md)
- [Phase 1 decisions](PHASE_1_DECISIONS.md) through
  [Phase 6 decisions](PHASE_6_DECISIONS.md)
- [RC0.1 remediation](RC0_1_SECURITY_REMEDIATION.md) and
  [RC0.2 remediation](RC0_2_SECURITY_REMEDIATION.md)
- [Invariant test matrix](INVARIANT_TEST_MATRIX.md)
- [Public API documentation inventory](PUBLIC_API_INVENTORY.md)

## Integration guidance

- [Examples](../Examples/README.md)
- [Consolidated migration guide](MIGRATIONS.md)
- [Contribution guide](../CONTRIBUTING.md)
- [Security policy](../SECURITY.md)

Examples are explanatory and non-normative. They do not implement confirmation,
consumption, execution, persistence, cryptography, trusted time, or audit.

## Historical archive

- Individual RC0.1 and RC0.2 migration records are retained for source-history
  traceability and are indexed by [MIGRATIONS.md](MIGRATIONS.md).
- Security-review summaries and the final consensus assessment are under
  [security/reviews](security/reviews/README.md).
- Completed milestones remain in [ROADMAP.md](ROADMAP.md); their historical test
  counts are evidence for those commits, not claims about the current checkout.
