/// A future host-authenticated binding between a subject and stated intent.
///
/// Phase 1 exposes the vocabulary but no public initializer, so callers cannot
/// fabricate authenticated intent through this API. The host attestation,
/// scope, freshness, and construction path are completed in Phase 4. This type
/// grants no authority by itself.
public struct UserIntentEnvelope: Sendable, Hashable {
    /// The future host-bound intent identifier.
    public let id: IntentID

    /// The future authenticated subject binding.
    public let subjectID: SubjectID

    /// Prevents public construction until Phase 4 defines authenticated creation.
    private init(id: IntentID, subjectID: SubjectID) {
        self.id = id
        self.subjectID = subjectID
    }
}

/// A future host-attested snapshot of authenticated security facts.
///
/// Phase 1 exposes no public initializer because ordinary construction must not
/// imply authentication, freshness, delegation, or authority. The authenticated
/// host path and temporal semantics are completed in Phase 4.
public struct SecurityContext: Sendable, Hashable {
    /// The future authenticated subject binding.
    public let subjectID: SubjectID

    /// The future authenticated tenant binding.
    public let tenantID: TenantID

    /// The future authenticated session binding.
    public let sessionID: SessionID

    /// Prevents public construction until Phase 4 defines host attestation.
    private init(subjectID: SubjectID, tenantID: TenantID, sessionID: SessionID) {
        self.subjectID = subjectID
        self.tenantID = tenantID
        self.sessionID = sessionID
    }
}
