/// A bounded privacy-safe identity for one host-collected proposal assessment.
public struct ProposalAssessmentID: Sendable, Hashable, Comparable {
    /// The exact validated lowercase ASCII value.
    public let rawValue: String

    /// Validates correlation syntax without assessing or trusting a proposal.
    public init(validating rawValue: String) throws {
        try Phase4Validation.validateIdentifier(rawValue)
        self.rawValue = rawValue
    }

    /// Orders identities by exact ASCII byte order.
    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// Privacy-safe host declarations identifying the lineage collected for a proposal.
///
/// The identifiers refer to separately validated evidence. They contain no raw
/// prompt, document, tool output, argument, credential, or secret. Empty arrays
/// mean that no records or collection boundaries were represented; they are not
/// claims of global completeness.
public struct ProposalAssessmentClaim: Sendable, Hashable {
    /// Independent host-collected assessment identity.
    public let id: ProposalAssessmentID
    /// Exact untrusted proposal correlation identity being assessed.
    public let proposalID: ProposalID
    /// Exact provenance record identities expected at the Phase 4 handoff.
    public let provenanceIDs: [ProvenanceID]
    /// Exact influence collection identities expected at the Phase 4 handoff.
    public let influenceCollectionIDs: [CollectionBoundaryID]

    /// Validates bounded, duplicate-free privacy-safe assessment declarations.
    public init(
        id: ProposalAssessmentID,
        proposalID: ProposalID,
        provenanceIDs: [ProvenanceID],
        influenceCollectionIDs: [CollectionBoundaryID]
    ) throws {
        try Phase4Validation.validateIdentifier(proposalID.rawValue)
        guard provenanceIDs.count <= Phase4Limits.maximumProvenanceRecords else {
            throw Phase4Error.make(
                .resourceLimitExceeded,
                field: .proposalAssessment,
                limit: Phase4Limits.maximumProvenanceRecords
            )
        }
        guard influenceCollectionIDs.count <= Phase4Limits.maximumCollectionBoundaries else {
            throw Phase4Error.make(
                .resourceLimitExceeded,
                field: .proposalAssessment,
                limit: Phase4Limits.maximumCollectionBoundaries
            )
        }
        guard Set(provenanceIDs).count == provenanceIDs.count,
            Set(influenceCollectionIDs).count == influenceCollectionIDs.count
        else {
            throw Phase4Error.make(.invalidProposalAssessment, field: .proposalAssessment)
        }
        self.id = id
        self.proposalID = proposalID
        self.provenanceIDs = provenanceIDs.sorted()
        self.influenceCollectionIDs = influenceCollectionIDs.sorted()
    }
}

/// Controlled, boundary-local continuity evidence for one proposal assessment.
///
/// This value binds only privacy-safe identities. `CanonicalRequest` binds it to
/// the exact validated request structurally; canonicalization v1 bytes remain
/// unchanged. The private strong boundary reference cannot be recovered by a
/// caller and prevents a later boundary object from replacing this domain.
public struct ProposalAssessmentReference: Sendable, Hashable {
    /// Independent host-collected assessment identity.
    public let id: ProposalAssessmentID
    /// Exact untrusted proposal identity assessed by the host collector.
    public let proposalID: ProposalID
    /// Exact expected provenance identities in deterministic order.
    public let provenanceIDs: [ProvenanceID]
    /// Exact expected influence collection identities in deterministic order.
    public let influenceCollectionIDs: [CollectionBoundaryID]
    private let capabilityBoundary: HostCapabilityBoundary

    fileprivate init(
        claim: ProposalAssessmentClaim,
        capabilityBoundary: HostCapabilityBoundary
    ) {
        id = claim.id
        proposalID = claim.proposalID
        provenanceIDs = claim.provenanceIDs
        influenceCollectionIDs = claim.influenceCollectionIDs
        self.capabilityBoundary = capabilityBoundary
    }

    func isBound(to capabilityBoundary: HostCapabilityBoundary) -> Bool {
        self.capabilityBoundary === capabilityBoundary
    }

    /// Exact structural equality includes opaque host-domain reference identity.
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id && lhs.proposalID == rhs.proposalID
            && lhs.provenanceIDs == rhs.provenanceIDs
            && lhs.influenceCollectionIDs == rhs.influenceCollectionIDs
            && lhs.capabilityBoundary === rhs.capabilityBoundary
    }

    /// Hashing exposes only privacy-safe descriptive fields; equality still
    /// checks the private reference identity.
    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
        hasher.combine(proposalID)
        hasher.combine(provenanceIDs)
        hasher.combine(influenceCollectionIDs)
    }
}

/// Controlled construction of a proposal assessment reference.
public enum ProposalAssessmentValidator: Sendable {
    /// Binds one exact proposal identity to host-collected lineage identities.
    ///
    /// The proposal's descriptive Phase 1 provenance and influences remain
    /// untrusted declarations and cannot upgrade Phase 4 trust.
    public static func validate(
        _ claim: ProposalAssessmentClaim,
        proposal: ToolProposal,
        hostCapabilityBoundary: HostCapabilityBoundary
    ) throws -> ProposalAssessmentReference {
        guard claim.proposalID == proposal.id else {
            throw Phase4Error.make(.proposalAssessmentMismatch, field: .proposalAssessment)
        }
        return ProposalAssessmentReference(
            claim: claim,
            capabilityBoundary: hostCapabilityBoundary
        )
    }
}
