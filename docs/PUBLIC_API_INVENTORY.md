# Public API Documentation Inventory

Every `public` declaration in `Sources/SecureToolKitCore` must have an adjacent
Swift documentation comment; `check_phase1_structure.py` through
`check_phase6_structure.py` enforce that rule. This inventory maps API families
to their current contract and ADR chain. It does not replace the source comments.

| API family | Source files | Current contract | ADRs |
|---|---|---|---|
| Foundational identifiers and untrusted proposals | `Identifiers.swift`, `Proposals.swift`, `RestrictedArtifacts.swift` | [API design](../API_DESIGN.md), [Phase 1](PHASE_1_DECISIONS.md) | ADR-0001–0009 |
| Tool registry and definitions | `ToolRegistryIdentifiers.swift`, `ToolRegistryErrors.swift`, `ToolRegistryValidation.swift`, `ToolDefinitions.swift`, `ToolRegistry.swift` | [Phase 2](PHASE_2_DECISIONS.md) | ADR-0012–0015, ADR-0035 |
| Schema and canonical request | `SchemaErrors.swift`, `SchemaModel.swift`, `CanonicalRequest.swift` | [Phase 3](PHASE_3_DECISIONS.md) | ADR-0016–0019, ADR-0035, ADR-0037–0038 |
| Proposal assessment | `ProposalAssessment.swift` | [RC0.2 remediation](RC0_2_SECURITY_REMEDIATION.md) | ADR-0037 |
| Host authority and attestations | `HostCapabilityBoundary.swift`, `HostAttestations.swift`, `AuthenticatedContext.swift` | [Phase 4](PHASE_4_DECISIONS.md) | ADR-0020–0021, ADR-0035–0036, ADR-0038 |
| Provenance, influence, and lineage | `Phase4Identifiers.swift`, `Phase4Errors.swift`, `Phase4Lineage.swift` | [Phase 4](PHASE_4_DECISIONS.md) | ADR-0022–0023, ADR-0037 |
| Evaluation input | `EvaluationInput.swift` | [Phase 4](PHASE_4_DECISIONS.md) | ADR-0024, ADR-0036–0038 |
| Policy model/publication/evaluation | `PolicyIdentifiers.swift`, `PolicyErrors.swift`, `PolicyModel.swift`, `PolicySnapshot.swift`, `PolicyEvaluation.swift`, `PolicyDecisions.swift` | [Phase 5](PHASE_5_DECISIONS.md) | ADR-0025–0029, ADR-0036, ADR-0038, ADR-0040–0041 |
| Authorization issuance and validation | `AuthorizationIdentifiers.swift`, `AuthorizationErrors.swift`, `AuthorizationModel.swift`, `AuthorizationArtifacts.swift`, `AuthorizationValidation.swift` | [Phase 6](PHASE_6_DECISIONS.md) | ADR-0030–0034, ADR-0039–0041 |

## Negative API-shape guarantees

- Controlled values have no public initializer where their construction would
  imply authenticated evidence, evaluated policy, authorization, confirmation,
  audit, or execution authority.
- The package exposes no executor target, closure/callback tool interface,
  parser, networking, persistence, cryptographic, trusted-clock, confirmation,
  or audit-sink API.
- An allow `PolicyDecision` is not `Authorization`; validation is repeatable and
  does not consume; `AuthorizationConsumptionBinding` is not a receipt.
- The independently retained `HostCapabilityBoundary` is never recoverable from
  a controlled artifact.

The exact checked declarations are the source of truth. Any new public API needs
an approved phase, adjacent documentation, an example where appropriate, ADR
mapping, negative tests, and structural-check coverage.
