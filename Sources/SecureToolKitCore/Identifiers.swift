/// A host-supplied identifier for a tool definition's logical tool.
///
/// Phase 2 accepts only exact lowercase ASCII namespace segments. Construction
/// validates but does not register a tool or grant authority. The library never
/// trims, lowercases, normalizes, repairs, or aliases rejected input.
public struct ToolID: Sendable, Hashable {
    /// The exact validated identifier value.
    public let rawValue: String

    /// Validates an exact host- or proposal-supplied identifier.
    ///
    /// Invalid syntax fails closed with a privacy-safe `ToolRegistryError`.
    public init(validating rawValue: String) throws {
        try ToolRegistryValidation.validateToolID(rawValue)
        self.rawValue = rawValue
    }
}

/// A host-supplied version identifier for a tool.
///
/// A version is a canonical positive integer generation. It has no semantic
/// version components and no loose lexical ordering. Construction grants no
/// authority; registry lookup always requires an exact version.
public struct ToolVersion: Sendable, Hashable, Comparable {
    /// The validated positive numeric generation.
    public let generation: UInt64

    /// The canonical decimal representation of the generation.
    public var rawValue: String {
        String(generation)
    }

    /// Validates a canonical positive decimal version supplied as text.
    public init(validating rawValue: String) throws {
        generation = try ToolRegistryValidation.validatePositiveGeneration(
            rawValue,
            invalidReason: .invalidToolVersion,
            field: .toolVersion
        )
    }

    /// Validates a positive numeric generation supplied explicitly by the host.
    public init(generation: UInt64) throws {
        guard generation > 0 else {
            throw ToolRegistryError.make(.invalidToolVersion, field: .toolVersion)
        }
        self.generation = generation
    }

    /// Compares exact numeric generations for deterministic registry ordering.
    public static func < (lhs: ToolVersion, rhs: ToolVersion) -> Bool {
        lhs.generation < rhs.generation
    }
}

/// A host-supplied identifier for one versioned tool definition.
///
/// This identifier is independent from `(ToolID, ToolVersion)` and must be
/// unique within a snapshot. Construction does not publish or authorize a
/// definition.
public struct ToolDefinitionID: Sendable, Hashable {
    /// The exact validated host-supplied identifier value.
    public let rawValue: String

    /// Validates a lowercase ASCII alphanumeric/hyphen definition identifier.
    public init(validating rawValue: String) throws {
        try ToolRegistryValidation.validateOpaqueIdentifier(
            rawValue,
            invalidReason: .invalidDefinitionID,
            field: .definitionID
        )
        self.rawValue = rawValue
    }
}

/// An identifier assigned by the host to an untrusted tool proposal.
///
/// It provides correlation only and grants no authority. Generation and
/// uniqueness remain host responsibilities.
public struct ProposalID: Sendable, Hashable {
    /// The host-supplied identifier value.
    public let rawValue: String

    /// Creates a proposal identifier without generating or validating it.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}

/// An identifier assigned by the authenticated host to a user-intent record.
///
/// The identifier alone does not authenticate intent or grant authority.
/// Intent binding and freshness are completed in Phase 4.
public struct IntentID: Sendable, Hashable {
    /// The host-supplied identifier value.
    public let rawValue: String

    /// Creates an identifier value; it does not create authenticated intent.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}

/// A host-supplied identifier for a policy.
///
/// It does not install policy or imply an allow decision. Policy loading and
/// evaluation are completed in Phase 5.
public struct PolicyID: Sendable, Hashable {
    /// The host-supplied identifier value.
    public let rawValue: String

    /// Creates an unvalidated policy identifier.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}

/// A host-supplied policy version identifier.
///
/// Phase 1 assigns no ordering or compatibility semantics. Those semantics are
/// completed with deterministic policy evaluation in Phase 5.
public struct PolicyVersion: Sendable, Hashable {
    /// The host-supplied version value.
    public let rawValue: String

    /// Creates an unvalidated policy version.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}

/// An identifier for a policy-decision record.
///
/// It is correlation data only, may be supplied by an untrusted caller in
/// Phase 1, and is not execution authority. Decision creation moves to Phase 5.
public struct DecisionID: Sendable, Hashable {
    /// The host-supplied identifier value.
    public let rawValue: String

    /// Creates a decision identifier without creating a trusted decision.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}

/// An identifier reserved for a future authorization artifact.
///
/// The identifier is not an authorization and grants no authority. Issuance,
/// verification, protection, expiry, and consumption are completed in Phase 6.
public struct AuthorizationID: Sendable, Hashable {
    /// The host-supplied identifier value.
    public let rawValue: String

    /// Creates an identifier value; it does not create an authorization.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}

/// An identifier reserved for a future host-confirmation challenge.
///
/// It does not prove presentation, user presence, approval, or canonical
/// binding. Confirmation behavior is completed in Phase 7.
public struct ApprovalChallengeID: Sendable, Hashable {
    /// The host-supplied identifier value.
    public let rawValue: String

    /// Creates an identifier value; it does not create a valid challenge.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}

/// An identifier reserved for a future privacy-minimized audit event.
///
/// It provides no integrity or tamper evidence by itself. Audit sequencing and
/// integrity are completed in Phase 8.
public struct AuditEventID: Sendable, Hashable {
    /// The host-supplied identifier value.
    public let rawValue: String

    /// Creates an identifier value; it does not append an audit event.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}

/// A host-supplied correlation key for one logical operation.
///
/// Phase 1 does not enforce uniqueness, persistence, atomicity, replay
/// prevention, or consumption. Those behaviors are completed in Phase 6.
public struct IdempotencyKey: Sendable, Hashable {
    /// The host-supplied identifier value.
    public let rawValue: String

    /// Creates a key without generating or reserving it.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}

/// A host-supplied identifier for an authenticated or claimed subject.
///
/// Construction does not authenticate the subject. Authenticated binding is a
/// host responsibility completed in SecureToolKit's Phase 4 contracts.
public struct SubjectID: Sendable, Hashable {
    /// The host-supplied identifier value.
    public let rawValue: String

    /// Creates an identifier value without authenticating it.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}

/// A host-supplied identifier for a tenant security boundary.
///
/// It is nominally distinct from subject and session identifiers and grants no
/// tenant access. Context binding is completed in Phase 4.
public struct TenantID: Sendable, Hashable {
    /// The host-supplied identifier value.
    public let rawValue: String

    /// Creates an identifier value without validating tenant membership.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}

/// A host-supplied identifier for an authenticated session.
///
/// Construction does not authenticate a session or establish freshness.
/// Security-context validation is completed in Phase 4.
public struct SessionID: Sendable, Hashable {
    /// The host-supplied identifier value.
    public let rawValue: String

    /// Creates an identifier value without authenticating the session.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}

/// A closed Phase 2 identifier for a maximum capability category.
///
/// The small built-in vocabulary is registry taxonomy scaffolding, not a grant,
/// user intent, policy result, or complete production taxonomy. Phase 5 defines
/// capability intersection and authorization semantics.
public struct CapabilityID: Sendable, Hashable {
    /// Maximum capability to read classified data.
    public static let dataRead = CapabilityID(rawValue: "data.read")

    /// Maximum capability to mutate classified data.
    public static let dataWrite = CapabilityID(rawValue: "data.write")

    /// Maximum capability to communicate outside the host boundary.
    public static let communicationExternal = CapabilityID(rawValue: "communication.external")

    /// Maximum capability to initiate a financial transfer.
    public static let financialTransfer = CapabilityID(rawValue: "financial.transfer")

    /// Maximum capability to delete a resource.
    public static let resourceDelete = CapabilityID(rawValue: "resource.delete")

    /// The exact known capability identifier value.
    public let rawValue: String

    /// Accepts only one exact identifier from the closed Phase 2 vocabulary.
    public init(validating rawValue: String) throws {
        switch rawValue {
        case CapabilityID.dataRead.rawValue:
            self = .dataRead
        case CapabilityID.dataWrite.rawValue:
            self = .dataWrite
        case CapabilityID.communicationExternal.rawValue:
            self = .communicationExternal
        case CapabilityID.financialTransfer.rawValue:
            self = .financialTransfer
        case CapabilityID.resourceDelete.rawValue:
            self = .resourceDelete
        default:
            throw ToolRegistryError.make(.invalidCapability, field: .capabilities)
        }
    }

    private init(rawValue: String) {
        self.rawValue = rawValue
    }
}

/// A host-supplied identifier for a resource referenced by a proposal or capability.
///
/// Construction does not prove that the resource exists or that the subject may
/// access it. Phase 2 capability declarations deliberately do not accept this
/// type; resource constraint and policy semantics are deferred to Phase 5.
public struct ResourceID: Sendable, Hashable {
    /// The host-supplied identifier value.
    public let rawValue: String

    /// Creates an unvalidated resource identifier.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}
