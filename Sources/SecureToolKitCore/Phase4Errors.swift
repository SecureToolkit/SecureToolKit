/// Stable, privacy-safe reasons for Phase 4 validation failure.
///
/// These reasons describe rejected identity, lineage, freshness, or binding
/// data. They are not policy outcomes and never grant authority.
public enum Phase4FailureReason: Sendable, Hashable {
    /// A Phase 4 identifier violated its exact bounded syntax.
    case invalidIdentifier
    /// A closed Phase 4 version was not understood.
    case unsupportedVersion
    /// A supplied validity window was malformed.
    case invalidValidityWindow
    /// A fact was evaluated before its inclusive not-before boundary.
    case notYetValid
    /// A fact was evaluated at or after its exclusive expiry boundary.
    case expired
    /// A host authority declaration was empty, duplicate, or excessive.
    case invalidHostAuthority
    /// Role-specific authority scopes did not share one entitlement ceiling.
    case authorityScopeMismatch
    /// More than one configured authority claimed the same issuer role.
    case duplicateRoleAuthority
    /// An attestation was missing or structurally invalid.
    case invalidAttestation
    /// An attestation issuer was not the selected host authority.
    case attestationIssuerMismatch
    /// An authority or attestation role did not match the fact category.
    case attestationRoleMismatch
    /// An attestation did not bind the required subject, tenant, or session.
    case attestationScopeMismatch
    /// An attestation did not bind the required fact identity.
    case attestationFactMismatch
    /// A security-context claim was invalid or incompatible.
    case invalidSecurityContext
    /// A required delegation attestation was absent or mismatched.
    case delegationMismatch
    /// An intent claim or structured scope was invalid.
    case invalidIntent
    /// A subject binding differed across validated inputs.
    case subjectMismatch
    /// A tenant binding differed across validated inputs.
    case tenantMismatch
    /// A session binding differed across validated inputs.
    case sessionMismatch
    /// Intent and evaluation renewal generations differed.
    case renewalMismatch
    /// Intent did not bind the exact canonical request or tool identity.
    case requestMismatch
    /// A proposal assessment was malformed or did not identify the proposal.
    case invalidProposalAssessment
    /// Proposal assessment continuity differed across protocol handoffs.
    case proposalAssessmentMismatch
    /// Intended or requested capabilities exceeded an explicit bound.
    case capabilityScopeMismatch
    /// Intended or requested resources exceeded an explicit bound.
    case resourceScopeMismatch
    /// A provenance record was malformed or referenced inconsistently.
    case invalidProvenance
    /// Two provenance records used the same exact identifier.
    case duplicateProvenanceID
    /// A requested provenance trust upgrade was not supported.
    case invalidTrustUpgrade
    /// An influence record or collection declaration was malformed.
    case invalidInfluence
    /// Two influence records used the same exact identifier.
    case duplicateInfluenceID
    /// An influence parent reference did not identify a supplied record.
    case missingInfluenceParent
    /// Influence parent relationships contained a cycle.
    case influenceCycle
    /// Influence records crossed incompatible collection boundaries.
    case collectionBoundaryMismatch
    /// A complete influence claim lacked matching collector evidence.
    case invalidInfluenceCompleteness
    /// A deterministic Phase 4 collection or aggregate bound was exceeded.
    case resourceLimitExceeded
    /// Complete EvaluationInput construction rejected without partial output.
    case evaluationInputRejected
}

/// Safe field categories associated with Phase 4 failures.
///
/// Categories contain no raw prompt, document, secret, or rejected content.
public enum Phase4Field: Sendable, Hashable {
    /// A typed identifier field.
    case identifier
    /// An explicit version field.
    case version
    /// An issued-at, not-before, expiry, or evaluation-time field.
    case validity
    /// A host authority declaration.
    case hostAuthority
    /// A host attestation declaration or reference.
    case attestation
    /// An authenticated subject binding.
    case subject
    /// A tenant boundary binding.
    case tenant
    /// A session or session-independent binding.
    case session
    /// A delegation reference.
    case delegation
    /// A structured intent target or scope.
    case intentScope
    /// Intended or requested capability classifications.
    case capabilities
    /// Intended or requested exact resources.
    case resources
    /// Provenance records or transformations.
    case provenance
    /// Influence records or parent relationships.
    case influence
    /// An influence collection boundary or completeness assertion.
    case collectionBoundary
    /// Complete EvaluationInput construction.
    case evaluationInput
    /// Privacy-safe proposal assessment and lineage correlation.
    case proposalAssessment
}

/// A typed privacy-safe Phase 4 validation error.
///
/// The error never echoes raw prompts, documents, tokens, secrets, personal
/// data, or attacker-controlled display text.
public struct Phase4Error: Sendable, Hashable, Error {
    /// The stable machine-readable rejection reason.
    public let reason: Phase4FailureReason

    /// A safe field category, when useful for operator diagnostics.
    public let field: Phase4Field?

    /// The applicable public deterministic limit, when one was exceeded.
    public let limit: Int?
}

/// Deterministic limits for Phase 4 identity and lineage validation.
///
/// Values beyond these limits reject without truncation or permissive fallback.
public enum Phase4Limits: Sendable {
    /// Maximum UTF-8 bytes in a Phase 4 restricted identifier.
    public static let maximumIdentifierLength = 64
    /// Maximum authority roles or validated attestations in one input.
    public static let maximumAttestations = 16
    /// Maximum authentication-method classifications in one context.
    public static let maximumAuthenticationMethods = 8
    /// Maximum intended capability classifications.
    public static let maximumIntentCapabilities = 8
    /// Maximum exact resource identifiers in an intent or request scope.
    public static let maximumIntentResources = 16
    /// Maximum provenance records in one evaluation input.
    public static let maximumProvenanceRecords = 64
    /// Maximum ordered transformations on one provenance record.
    public static let maximumProvenanceTransformations = 8
    /// Maximum influence records in one evaluation input.
    public static let maximumInfluenceRecords = 64
    /// Maximum total influence parent edges.
    public static let maximumInfluenceEdges = 128
    /// Maximum separately represented influence collection boundaries.
    public static let maximumCollectionBoundaries = 8
    /// Maximum bytes in non-authoritative intent display text.
    public static let maximumDisplayTextLength = 160
    /// Maximum explicitly supplied Unix-epoch second (2100-01-01 UTC).
    public static let maximumEpochSecond: UInt64 = 4_102_444_800
}

extension Phase4Error {
    static func make(
        _ reason: Phase4FailureReason,
        field: Phase4Field? = nil,
        limit: Int? = nil
    ) -> Phase4Error {
        Phase4Error(reason: reason, field: field, limit: limit)
    }
}
