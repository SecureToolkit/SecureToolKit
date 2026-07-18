/// Stable privacy-safe Phase 7 failure reasons in protocol precedence order.
public enum Phase7FailureReason: String, Sendable, Hashable, CaseIterable {
    case limitExceeded
    case unknownField
    case duplicateField
    case missingField
    case unsupportedSemanticVersion
    case unsupportedRepresentationVersion
    case invalidIdentifier
    case invalidRequirement
    case decisionIneligible
    case obligationUnsatisfied
    case hostAuthorityMismatch
    case confirmationAuthorityMissing
    case confirmationAuthorityMismatch
    case subjectMismatch
    case tenantMismatch
    case sessionMismatch
    case delegationMismatch
    case challengeMismatch
    case artifactMismatch
    case invalidResponse
    case confirmationDeclined
    case presentationMismatch
    case invalidTimeOrder
    case challengeExpired
    case confirmationExpired
    case freshnessInvalid
    case policyMismatch
    case scopeMismatch
    case prospectiveAuthorizationMismatch
    case consumptionBindingMismatch
    case independentExpectationMismatch
    case requiredFacilityUnavailable
}

/// Closed privacy-safe field categories for Phase 7 failures.
public enum Phase7Field: String, Sendable, Hashable, CaseIterable {
    case structure
    case semanticVersion
    case representationVersion
    case identifier
    case requirement
    case policy
    case hostAuthority
    case confirmationAuthority
    case subject
    case tenant
    case session
    case delegation
    case challenge
    case artifact
    case response
    case presentation
    case challengeLifetime
    case confirmationLifetime
    case authorizationLifetime
    case freshness
    case capabilities
    case resources
    case prospectiveAuthorization
    case replayIdentity
    case consumptionIdentity
    case consumptionBinding
    case validationContext
}

/// Complete portable Phase 7 failure record.
///
/// The record deliberately carries no rejected value, free-form explanation,
/// prompt, document, credential, secret, or implementation diagnostic.
public struct Phase7Failure: Error, Sendable, Hashable {
    /// The single stable primary reason.
    public let reason: Phase7FailureReason
    /// The optional single privacy-safe field category.
    public let field: Phase7Field?
    /// The optional public unsigned limit, present only for `limitExceeded`.
    public let limit: UInt64?

    /// Constructs a structurally valid portable failure.
    ///
    /// Returns `nil` when a limit is supplied for any reason other than
    /// `limitExceeded`.
    public init?(
        reason: Phase7FailureReason,
        field: Phase7Field? = nil,
        limit: UInt64? = nil
    ) {
        guard reason == .limitExceeded || limit == nil else { return nil }
        self.init(checkedReason: reason, field: field, limit: limit)
    }

    private init(
        checkedReason reason: Phase7FailureReason,
        field: Phase7Field?,
        limit: UInt64?
    ) {
        self.reason = reason
        self.field = field
        self.limit = limit
    }

    static func make(
        _ reason: Phase7FailureReason,
        field: Phase7Field? = nil
    ) -> Self {
        Self(checkedReason: reason, field: field, limit: nil)
    }

    static func limitExceeded(field: Phase7Field, limit: UInt64) -> Self {
        Self(checkedReason: .limitExceeded, field: field, limit: limit)
    }
}
