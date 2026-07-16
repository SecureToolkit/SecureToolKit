# RC0.2 Migration Guide

> Current second ordered migration step. See the
> [consolidated migration index](MIGRATIONS.md) before migrating.

RC0.2 intentionally changes pre-1.0 Phase 3–6 APIs. Migrate in this order.

1. Retain one `HostCapabilityBoundary` strongly for each host domain. Do not
   expose it to untrusted plugins.
2. Replace a shared all-role authority with role-specific `HostAuthority` values
   where components are separable. All role authorities must use one exact
   `HostAuthorityScope`. A monolithic authority is supported only for a trusted
   monolithic-host profile.
3. Give policy publishers a `.policyAdministrationAuthority` and pass that
   authority plus the independently retained boundary to policy publication.
4. Before canonicalization, construct a bounded `ProposalAssessmentClaim`, then
   validate it against the exact `ToolProposal` and retained boundary. Pass the
   resulting reference and boundary to `SchemaValidator`.
5. Pass the same proposal assessment and boundary to provenance and influence
   validation. Pass the boundary independently to `EvaluationInputValidator`.
6. For resource-free tools, pass `resources: []` consistently through host,
   intent, request, policy, authorization expectation, and validation. Do not
   use a sentinel resource. Nonempty canonical resources still require exact
   nonempty ceilings.
7. Pass the independently retained boundary to `PolicyEvaluator.evaluate`.
   Decisions now retain exact snapshot and policy content.
8. Replace `.requireFreshEvaluation` with
   `.maximumEvaluationAgeSeconds(positiveBound)`. Pass explicit `issuedAt` to
   `AuthorizationIssuer.issue`; it is no longer inferred from evaluation time.
9. Add `authorizationID` to every `AuthorizationValidationContext`. The expected
   value must come from host workflow state, not from the artifact being checked.
10. After validation, use `result.consumptionBinding` as the complete logical key
    material for a future host-owned atomic store. It is not a receipt and no
    store exists in RC0.2. Do not key solely on replay or consumption ID.

Canonicalization v1 bytes have not changed. Complete `CanonicalRequest` equality
now includes proposal assessment and was already stronger than byte equality.
Any future signature, hash, approval, audit commitment, or portable encoding
must bind a complete structural envelope or introduce a new versioned encoding.

RC0.2 remains non-production-ready for the deployment blockers listed in
[RC0_2_SECURITY_REMEDIATION.md](RC0_2_SECURITY_REMEDIATION.md).
