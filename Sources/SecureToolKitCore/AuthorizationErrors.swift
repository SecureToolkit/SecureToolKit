/// Stable privacy-safe Phase 6 failure reasons.
public enum AuthorizationFailureReason: Sendable, Hashable {
    case invalidIdentifier
    case invalidReplayIdentity
    case invalidConsumptionIdentity
    case invalidLifetime
    case lifetimeLimitExceeded
    case decisionNotAllowed
    case confirmationRequired
    case obligationUnsatisfied
    case policyMismatch
    case evaluationMismatch
    case canonicalRequestMismatch
    case toolMismatch
    case registryMismatch
    case hostAuthorityMismatch
    case subjectMismatch
    case tenantMismatch
    case sessionMismatch
    case delegationMismatch
    case capabilityMismatch
    case resourceMismatch
    case expiredAuthorization
    case futureAuthorization
    case evaluationTooOld
    case authorizationIdentityMismatch
    case consumptionMismatch
    case generationMismatch
    case unsupportedVersion
    case authorizationRejected
}

/// Safe field categories for authorization failures.
public enum AuthorizationField: Sendable, Hashable {
    case identifier
    case version
    case generation
    case policy
    case evaluationInput
    case canonicalRequest
    case tool
    case registry
    case hostAuthority
    case subject
    case tenant
    case session
    case delegation
    case capabilities
    case resources
    case lifetime
    case replay
    case consumption
    case obligation
}

/// Typed Phase 6 error containing no prompt, secret, credential, or raw argument.
public struct AuthorizationError: Sendable, Hashable, Error {
    /// Stable machine-readable reason.
    public let reason: AuthorizationFailureReason
    /// Optional privacy-safe field category.
    public let field: AuthorizationField?
    /// Optional public deterministic limit.
    public let limit: UInt64?

    static func make(
        _ reason: AuthorizationFailureReason,
        field: AuthorizationField? = nil,
        limit: UInt64? = nil
    ) -> Self {
        Self(reason: reason, field: field, limit: limit)
    }
}

/// Public deterministic Phase 6 resource and lifetime limits.
public enum AuthorizationLimits: Sendable {
    /// Maximum UTF-8 bytes in an authorization identifier.
    public static let maximumIdentifierLength = 64
    /// Maximum representable authorization lifetime in seconds.
    public static let maximumLifetimeSeconds: UInt64 = 3_600
    /// Maximum effective capability classifications.
    public static let maximumCapabilities = 16
    /// Maximum exact effective resources.
    public static let maximumResources = 32
}

enum AuthorizationValidation {
    static func validateIdentifier(
        _ value: String,
        reason: AuthorizationFailureReason,
        field: AuthorizationField
    ) throws {
        let bytes = value.utf8
        guard
            !bytes.isEmpty, bytes.count <= AuthorizationLimits.maximumIdentifierLength,
            let first = bytes.first, let last = bytes.last,
            isLowercaseASCIIAlphanumeric(first), isLowercaseASCIIAlphanumeric(last),
            bytes.allSatisfy({ isLowercaseASCIIAlphanumeric($0) || $0 == 0x2D })
        else {
            throw AuthorizationError.make(
                reason,
                field: field,
                limit: UInt64(AuthorizationLimits.maximumIdentifierLength)
            )
        }
    }

    private static func isLowercaseASCIIAlphanumeric(_ byte: UInt8) -> Bool {
        (byte >= 0x61 && byte <= 0x7A) || (byte >= 0x30 && byte <= 0x39)
    }
}
