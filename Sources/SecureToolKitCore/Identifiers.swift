/// A host-supplied identifier for a tool definition's logical tool.
///
/// The value is not validated in Phase 1, is not interchangeable with any
/// other identifier type, and grants no authority. Tool identity rules are
/// completed by the Tool Registry in Phase 2.
public struct ToolID: Sendable, Hashable {
    /// The host-supplied, non-canonical identifier value.
    public let rawValue: String

    /// Creates an unvalidated identifier supplied by the host or proposal source.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}

/// A host-supplied version identifier for a tool.
///
/// Phase 1 performs no version parsing or comparison. The value grants no
/// authority; version resolution and retirement rules belong to Phase 2.
public struct ToolVersion: Sendable, Hashable {
    /// The host-supplied, non-canonical version value.
    public let rawValue: String

    /// Creates an unvalidated tool version.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}

/// A host-supplied identifier for one versioned tool definition.
///
/// Construction does not register or authorize a tool. Definition identity
/// and collision rules are completed in Phase 2.
public struct ToolDefinitionID: Sendable, Hashable {
    /// The host-supplied, non-canonical identifier value.
    public let rawValue: String

    /// Creates an unvalidated definition identifier.
    public init(rawValue: String) {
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

/// A host-supplied identifier for a capability category.
///
/// It identifies a claimed category but does not grant that capability.
/// Capability taxonomy and intersection behavior begin in Phases 2 and 5.
public struct CapabilityID: Sendable, Hashable {
    /// The host-supplied identifier value.
    public let rawValue: String

    /// Creates an unvalidated capability identifier.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}

/// A host-supplied identifier for a resource referenced by a proposal or capability.
///
/// Construction does not prove that the resource exists or that the subject may
/// access it. Resource constraint semantics are deferred to later phases.
public struct ResourceID: Sendable, Hashable {
    /// The host-supplied identifier value.
    public let rawValue: String

    /// Creates an unvalidated resource identifier.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}
