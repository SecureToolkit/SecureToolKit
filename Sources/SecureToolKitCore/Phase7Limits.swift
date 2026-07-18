/// Public deterministic Phase 7 structural and lifetime limits.
public enum Phase7Limits: Sendable {
    /// Minimum Challenge validity in seconds.
    public static let minimumChallengeLifetimeSeconds: UInt64 = 1
    /// Maximum Challenge validity in seconds.
    public static let maximumChallengeLifetimeSeconds: UInt64 = 300
    /// Minimum Confirmation validity in seconds.
    public static let minimumConfirmationLifetimeSeconds: UInt64 = 1
    /// Maximum Confirmation validity in seconds.
    public static let maximumConfirmationLifetimeSeconds: UInt64 = 3_600
    /// Minimum UTF-8 byte count for a Phase 7 identifier.
    public static let minimumIdentifierLength = 1
    /// Maximum UTF-8 byte count for a Phase 7 identifier.
    public static let maximumIdentifierLength = 64
    /// Exact number of permitted response tokens.
    public static let permittedResponseCount = 2
    /// Minimum number of Presentation Capabilities.
    public static let minimumPresentationCapabilities = 1
    /// Maximum number of Presentation Capabilities.
    public static let maximumPresentationCapabilities = 8
    /// Minimum number of Presentation Resources.
    public static let minimumPresentationResources = 0
    /// Maximum number of Presentation Resources.
    public static let maximumPresentationResources = 16
    /// Minimum number of Presentation reasons.
    public static let minimumPresentationReasons = 1
    /// Maximum number of Presentation reasons.
    public static let maximumPresentationReasons = 128
    /// Minimum number of Presentation obligations.
    public static let minimumPresentationObligations = 0
    /// Maximum number of Presentation obligations.
    public static let maximumPresentationObligations = 128
    /// Minimum aggregate members in one valid Challenge Binding.
    public static let minimumChallengeBindingCollectionMembers = 4
    /// Maximum aggregate members in one valid Challenge Binding.
    public static let maximumChallengeBindingCollectionMembers = 282
    /// Maximum root-inclusive Phase 7-owned record nesting.
    public static let maximumRecordNesting = 8
    /// Maximum Phase 7-owned structural nodes in a complete root artifact.
    public static let maximumStructuralNodes = 3_024
    /// Exact primary failure reason count for one failed transition.
    public static let primaryFailureReasonCount = 1
    /// Maximum safe field category count for one failed transition.
    public static let maximumSafeFieldCount = 1
    /// Maximum explicit epoch second inherited from the frozen protocol.
    public static let maximumEpochSecond: UInt64 = 4_102_444_800
}

/// Pure bounded arithmetic over explicit Host-supplied Phase 7 times.
///
/// These operations read no clock and confer no freshness or authority.
public enum Phase7TimeArithmetic: Sendable {
    /// Validates and returns a Challenge duration.
    public static func challengeDuration(
        issuedAt: UInt64,
        expiresAt: UInt64
    ) throws -> UInt64 {
        try duration(
            from: issuedAt,
            to: expiresAt,
            maximum: Phase7Limits.maximumChallengeLifetimeSeconds,
            field: .challengeLifetime
        )
    }

    /// Validates and returns a Confirmation duration.
    public static func confirmationDuration(
        confirmedAt: UInt64,
        expiresAt: UInt64
    ) throws -> UInt64 {
        try duration(
            from: confirmedAt,
            to: expiresAt,
            maximum: Phase7Limits.maximumConfirmationLifetimeSeconds,
            field: .confirmationLifetime
        )
    }

    private static func duration(
        from start: UInt64,
        to end: UInt64,
        maximum: UInt64,
        field: Phase7Field
    ) throws -> UInt64 {
        guard
            start <= Phase7Limits.maximumEpochSecond,
            end <= Phase7Limits.maximumEpochSecond,
            end > start
        else {
            throw Phase7Failure.make(.invalidTimeOrder, field: field)
        }

        let (value, overflow) = end.subtractingReportingOverflow(start)
        guard !overflow else {
            throw Phase7Failure.make(.invalidTimeOrder, field: field)
        }
        guard value <= maximum else {
            throw Phase7Failure.limitExceeded(field: field, limit: maximum)
        }
        return value
    }
}
