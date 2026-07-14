/// A reserved shell for a future scoped authorization artifact.
///
/// There is deliberately no public initializer: ordinary value construction
/// must never imply valid execution authority. Phase 6 will define protection,
/// issuance, verification, finite expiry, exact request binding, and atomic
/// single-use consumption. This Phase 1 shell cannot authorize or execute.
public struct Authorization: Sendable, Hashable {
    /// The future authorization identifier.
    public let id: AuthorizationID

    /// Prevents all ordinary construction before secure issuance exists.
    private init(id: AuthorizationID) {
        self.id = id
    }
}

/// A reserved shell for a future host-confirmation challenge.
///
/// There is deliberately no public initializer because ordinary construction
/// must not imply safe presentation, freshness, subject binding, canonical
/// argument binding, or approval. Those behaviors are completed in Phase 7.
public struct ApprovalChallenge: Sendable, Hashable {
    /// The future challenge identifier.
    public let id: ApprovalChallengeID

    /// Prevents public construction before bound challenge creation exists.
    private init(id: ApprovalChallengeID) {
        self.id = id
    }
}

/// A reserved shell for a future privacy-minimized audit record.
///
/// There is deliberately no public initializer because arbitrary construction
/// must not imply trusted ordering or tamper evidence. Phase 8 defines event
/// production, redaction, sequencing, integrity links, and sink behavior.
public struct AuditEvent: Sendable, Hashable {
    /// The future audit-event identifier.
    public let id: AuditEventID

    /// Prevents public construction before trusted event production exists.
    private init(id: AuditEventID) {
        self.id = id
    }
}
