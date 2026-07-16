# ADR-0037: Proposal-assessment continuity

- Status: Accepted
- Date: 2026-07-16

## Context

`ToolProposal.id` and its untrusted declarations disappeared during Phase 3.
Phase 4 lineage could therefore be assembled for a different proposal.

## Decision

The host creates a controlled `ProposalAssessmentReference` containing an
independent assessment ID, exact raw `ProposalID`, expected provenance IDs,
expected influence collection IDs, and a private host-domain binding. It stores
no prompt, document, tool output, raw argument, credential, or secret.

`SchemaValidator` requires the assessment and independently retained boundary,
then stores the reference in `CanonicalRequest` outside canonicalization v1
bytes. Provenance and influence validators retain the same exact reference.
`EvaluationInput` rejects any mismatch; decisions and authorizations preserve it
through their complete structural bindings.

Phase 1 `ToolProposal.provenance` and `.influences` remain explicitly untrusted
declarations. Durable evidence is deferred to audit; no global influence
completeness is claimed.

## Consequences

Phase 3 call sites must establish a privacy-safe host assessment before
canonicalization. Canonical-byte equality remains weaker than complete request
equality.

