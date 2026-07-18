private func validatePhase7Version(_ generation: UInt16, semantic: Bool) throws {
    guard generation == 1 else {
        throw Phase7Failure.make(
            semantic ? .unsupportedSemanticVersion : .unsupportedRepresentationVersion,
            field: semantic ? .semanticVersion : .representationVersion
        )
    }
}

/// The only Phase 7 semantic version understood by this implementation.
public enum Phase7SemanticVersion: Sendable, Hashable {
    case v1
    /// The canonical positive generation.
    public var generation: UInt16 { 1 }
    /// Rejects every generation other than one without negotiation.
    public init(validating generation: UInt16) throws {
        try validatePhase7Version(generation, semantic: true)
        self = .v1
    }
}

/// The only Confirmation Requirement representation version understood in v1.
public enum ConfirmationRequirementVersion: Sendable, Hashable {
    case v1
    /// The canonical positive generation.
    public var generation: UInt16 { 1 }
    /// Rejects every generation other than one without negotiation.
    public init(validating generation: UInt16) throws {
        try validatePhase7Version(generation, semantic: false)
        self = .v1
    }
}

/// The only Prospective Authorization Binding representation version.
public enum ProspectiveAuthorizationBindingVersion: Sendable, Hashable {
    case v1
    /// The canonical positive generation.
    public var generation: UInt16 { 1 }
    /// Rejects every generation other than one without negotiation.
    public init(validating generation: UInt16) throws {
        try validatePhase7Version(generation, semantic: false)
        self = .v1
    }
}

/// The only Confirmation Presentation Facts representation version.
public enum ConfirmationPresentationFactsVersion: Sendable, Hashable {
    case v1
    /// The canonical positive generation.
    public var generation: UInt16 { 1 }
    /// Rejects every generation other than one without negotiation.
    public init(validating generation: UInt16) throws {
        try validatePhase7Version(generation, semantic: false)
        self = .v1
    }
}

/// The only Confirmation Challenge Binding representation version.
public enum ConfirmationChallengeBindingVersion: Sendable, Hashable {
    case v1
    /// The canonical positive generation.
    public var generation: UInt16 { 1 }
    /// Rejects every generation other than one without negotiation.
    public init(validating generation: UInt16) throws {
        try validatePhase7Version(generation, semantic: false)
        self = .v1
    }
}

/// The only Confirmation Challenge representation version.
public enum ConfirmationChallengeVersion: Sendable, Hashable {
    case v1
    /// The canonical positive generation.
    public var generation: UInt16 { 1 }
    /// Rejects every generation other than one without negotiation.
    public init(validating generation: UInt16) throws {
        try validatePhase7Version(generation, semantic: false)
        self = .v1
    }
}

/// The only Confirmation Presentation Evidence representation version.
public enum ConfirmationPresentationEvidenceVersion: Sendable, Hashable {
    case v1
    /// The canonical positive generation.
    public var generation: UInt16 { 1 }
    /// Rejects every generation other than one without negotiation.
    public init(validating generation: UInt16) throws {
        try validatePhase7Version(generation, semantic: false)
        self = .v1
    }
}

/// The only Confirmation Authority Evidence representation version.
public enum ConfirmationAuthorityEvidenceVersion: Sendable, Hashable {
    case v1
    /// The canonical positive generation.
    public var generation: UInt16 { 1 }
    /// Rejects every generation other than one without negotiation.
    public init(validating generation: UInt16) throws {
        try validatePhase7Version(generation, semantic: false)
        self = .v1
    }
}

/// The only Confirmation Artifact Binding representation version.
public enum ConfirmationArtifactBindingVersion: Sendable, Hashable {
    case v1
    /// The canonical positive generation.
    public var generation: UInt16 { 1 }
    /// Rejects every generation other than one without negotiation.
    public init(validating generation: UInt16) throws {
        try validatePhase7Version(generation, semantic: false)
        self = .v1
    }
}

/// The only Confirmation Artifact representation version.
public enum ConfirmationArtifactVersion: Sendable, Hashable {
    case v1
    /// The canonical positive generation.
    public var generation: UInt16 { 1 }
    /// Rejects every generation other than one without negotiation.
    public init(validating generation: UInt16) throws {
        try validatePhase7Version(generation, semantic: false)
        self = .v1
    }
}

/// The only Confirmation Validation Context representation version.
public enum ConfirmationValidationContextVersion: Sendable, Hashable {
    case v1
    /// The canonical positive generation.
    public var generation: UInt16 { 1 }
    /// Rejects every generation other than one without negotiation.
    public init(validating generation: UInt16) throws {
        try validatePhase7Version(generation, semantic: false)
        self = .v1
    }
}

/// The only Confirmed Issuance Eligibility representation version.
public enum ConfirmedIssuanceEligibilityVersion: Sendable, Hashable {
    case v1
    /// The canonical positive generation.
    public var generation: UInt16 { 1 }
    /// Rejects every generation other than one without negotiation.
    public init(validating generation: UInt16) throws {
        try validatePhase7Version(generation, semantic: false)
        self = .v1
    }
}

/// The only Phase 7 Authorization Extension representation version.
public enum Phase7AuthorizationExtensionVersion: Sendable, Hashable {
    case v1
    /// The canonical positive generation.
    public var generation: UInt16 { 1 }
    /// Rejects every generation other than one without negotiation.
    public init(validating generation: UInt16) throws {
        try validatePhase7Version(generation, semantic: false)
        self = .v1
    }
}

/// The only Phase 7 Authorization representation version.
public enum Phase7AuthorizationVersion: Sendable, Hashable {
    case v1
    /// The canonical positive generation.
    public var generation: UInt16 { 1 }
    /// Rejects every generation other than one without negotiation.
    public init(validating generation: UInt16) throws {
        try validatePhase7Version(generation, semantic: false)
        self = .v1
    }
}

/// The only Phase 7 Authorization Consumption Binding representation version.
public enum Phase7AuthorizationConsumptionBindingVersion: Sendable, Hashable {
    case v1
    /// The canonical positive generation.
    public var generation: UInt16 { 1 }
    /// Rejects every generation other than one without negotiation.
    public init(validating generation: UInt16) throws {
        try validatePhase7Version(generation, semantic: false)
        self = .v1
    }
}

/// The only Phase 7 Issuance Output representation version.
public enum Phase7IssuanceOutputVersion: Sendable, Hashable {
    case v1
    /// The canonical positive generation.
    public var generation: UInt16 { 1 }
    /// Rejects every generation other than one without negotiation.
    public init(validating generation: UInt16) throws {
        try validatePhase7Version(generation, semantic: false)
        self = .v1
    }
}

/// The only Phase 7 Authorization Validation Context representation version.
public enum Phase7AuthorizationValidationContextVersion: Sendable, Hashable {
    case v1
    /// The canonical positive generation.
    public var generation: UInt16 { 1 }
    /// Rejects every generation other than one without negotiation.
    public init(validating generation: UInt16) throws {
        try validatePhase7Version(generation, semantic: false)
        self = .v1
    }
}

/// The only Phase 7 Authorization Reference representation version.
public enum Phase7AuthorizationReferenceVersion: Sendable, Hashable {
    case v1
    /// The canonical positive generation.
    public var generation: UInt16 { 1 }
    /// Rejects every generation other than one without negotiation.
    public init(validating generation: UInt16) throws {
        try validatePhase7Version(generation, semantic: false)
        self = .v1
    }
}

/// The only Phase 7 Authorization Validation Result representation version.
public enum Phase7AuthorizationValidationResultVersion: Sendable, Hashable {
    case v1
    /// The canonical positive generation.
    public var generation: UInt16 { 1 }
    /// Rejects every generation other than one without negotiation.
    public init(validating generation: UInt16) throws {
        try validatePhase7Version(generation, semantic: false)
        self = .v1
    }
}

/// Closed Confirmation Requirement kind vocabulary.
public enum ConfirmationRequirementKind: String, Sendable, Hashable, CaseIterable {
    case humanConfirmationRequired
}

/// Closed Confirmation response vocabulary in protocol tuple order.
public enum ConfirmationResponse: String, Sendable, Hashable, CaseIterable {
    case affirmative
    case nonAffirmative
}

/// Closed Presentation completeness vocabulary.
public enum ConfirmationPresentationCompleteness: String, Sendable, Hashable, CaseIterable {
    case allRequiredFieldsPresented
}

/// Closed Presentation interaction vocabulary.
public enum ConfirmationPresentationInteraction: String, Sendable, Hashable, CaseIterable {
    case explicitBinaryChoice
}

/// Closed Phase 7 Confirmation Authority role vocabulary.
public enum ConfirmationAuthorityRole: String, Sendable, Hashable, CaseIterable {
    case confirmationAuthority
}

/// Closed Phase 7 Consumption contract vocabulary.
public enum Phase7ConsumptionContract: String, Sendable, Hashable, CaseIterable {
    case atomicSingleUseRequired
}
