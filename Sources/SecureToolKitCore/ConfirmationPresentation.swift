/// Immutable, bounded security facts for a Host-owned confirmation presentation.
///
/// Every descriptive field comes from reviewed Tool Registry metadata; every
/// operation field comes from the exact prospective Authorization binding. The
/// record contains no raw prompt, document, Tool output, credential, secret,
/// raw argument, or Model-generated label. It grants no authority and defines
/// no UI, rendering, localization, callback, Validation, Consumption, or
/// Execution behavior. Construction is restricted to ``derive(from:challengeExpiresAt:)``.
public struct ConfirmationPresentationFacts: Sendable, Hashable {
    /// Closed Presentation Facts representation version.
    public let representationVersion: ConfirmationPresentationFactsVersion
    /// Exact reviewed Tool identity.
    public let toolID: ToolID
    /// Exact reviewed Tool version.
    public let toolVersion: ToolVersion
    /// Exact reviewed immutable Tool Definition identity.
    public let toolDefinitionID: ToolDefinitionID
    /// Exact bounded reviewed Tool display title.
    public let toolTitle: String
    /// Exact bounded reviewed Tool safe summary.
    public let toolSafeSummary: String
    /// Exact reviewed maximum Tool risk classification.
    public let risk: ToolRiskClassification
    /// Exact reviewed Tool side-effect classification.
    public let sideEffect: ToolSideEffectClassification
    /// Exact reviewed Tool reversibility classification.
    public let reversibility: ToolReversibilityClassification
    /// Exact authenticated prospective subject.
    public let subjectID: SubjectID
    /// Exact prospective tenant boundary.
    public let tenantID: TenantID
    /// Exact unchanged non-authoritative Policy Decision outcome.
    public let decisionOutcome: PolicyOutcome
    /// Exact unique frozen-ordered Policy Decision reasons.
    public let decisionReasons: [PolicyReasonCode]
    /// Exact unique frozen-ordered retained obligations.
    public let obligations: [PolicyObligation]
    /// Exact unique ASCII-ordered effective Capabilities.
    public let effectiveCapabilities: [CapabilityID]
    /// Exact unique ASCII-ordered effective Resources.
    public let effectiveResources: [ResourceID]
    /// Exact bound Phase 4 evaluation time.
    public let evaluationTime: EpochSeconds
    /// Exact explicit exclusive expiry selected for the future Challenge.
    public let challengeExpiresAt: EpochSeconds
    /// Exact prospective inclusive Authorization issue time.
    public let authorizationIssuedAt: EpochSeconds
    /// Exact prospective exclusive Authorization expiry.
    public let authorizationExpiresAt: EpochSeconds

    private init(
        prospectiveAuthorization: ProspectiveAuthorizationBinding,
        challengeExpiresAt: EpochSeconds
    ) {
        let binding = prospectiveAuthorization.frozenAuthorizationBinding
        let definition = binding.toolDefinition
        representationVersion = .v1
        toolID = definition.toolID
        toolVersion = definition.version
        toolDefinitionID = definition.id
        toolTitle = definition.metadata.display.title
        toolSafeSummary = definition.metadata.display.safeSummary
        risk = definition.metadata.security.risk
        sideEffect = definition.metadata.security.sideEffect
        reversibility = definition.metadata.security.reversibility
        subjectID = binding.subjectID
        tenantID = binding.tenantID
        decisionOutcome = binding.policyDecision.outcome
        decisionReasons = binding.policyDecision.reasons
        obligations = binding.policyDecision.obligations
        effectiveCapabilities = prospectiveAuthorization.effectiveScope.capabilities
        effectiveResources = prospectiveAuthorization.effectiveScope.resources
        evaluationTime = prospectiveAuthorization.freshness.evaluationTime
        self.challengeExpiresAt = challengeExpiresAt
        authorizationIssuedAt = prospectiveAuthorization.lifetime.issuedAt
        authorizationExpiresAt = prospectiveAuthorization.lifetime.expiresAt
    }

    /// Deterministically derives the complete safe facts for a later Challenge.
    ///
    /// `challengeExpiresAt` is the accepted contract's explicit Host-selected
    /// time fact; it is not a label or authority source. All other values are
    /// derived from the exact prospective binding, including the reviewed Tool
    /// metadata frozen inside it. No caller can replace title or summary text.
    /// The transition reads no clock and returns no partial facts on failure.
    /// Validation remains pure and non-consuming. The Host must later obtain an
    /// affirmative authenticated confirmation, atomically Consume the final
    /// exact binding, and keep Execution outside this library:
    ///
    /// ```text
    /// 1. freeze input; 2. evaluate Policy; 3. derive Requirement;
    /// 4. construct prospective binding; 5. derive Presentation Facts;
    /// 6. construct Challenge; 7. present exact facts and collect response;
    /// 8. construct affirmative Artifact; 9. validate to Eligibility;
    /// 10. repeat issuance checks; 11. construct Phase 7 Authorization;
    /// 12. construct final Consumption binding; 13. validate Authorization;
    /// 14. Host atomically consumes once; 15. Host may then execute.
    /// ```
    public static func derive(
        from prospectiveAuthorization: ProspectiveAuthorizationBinding,
        challengeExpiresAt: EpochSeconds
    ) throws -> Self {
        let decision = prospectiveAuthorization.frozenAuthorizationBinding.policyDecision
        guard !decision.reasons.isEmpty else {
            throw Phase7Failure.make(.presentationMismatch, field: .presentation)
        }
        guard decision.reasons.count <= Phase7Limits.maximumPresentationReasons else {
            throw Phase7Failure.limitExceeded(
                field: .presentation,
                limit: UInt64(Phase7Limits.maximumPresentationReasons)
            )
        }
        guard decision.obligations.count <= Phase7Limits.maximumPresentationObligations else {
            throw Phase7Failure.limitExceeded(
                field: .presentation,
                limit: UInt64(Phase7Limits.maximumPresentationObligations)
            )
        }
        let capabilities = prospectiveAuthorization.effectiveScope.capabilities
        guard !capabilities.isEmpty else {
            throw Phase7Failure.make(.presentationMismatch, field: .capabilities)
        }
        guard capabilities.count <= Phase7Limits.maximumPresentationCapabilities else {
            throw Phase7Failure.limitExceeded(
                field: .capabilities,
                limit: UInt64(Phase7Limits.maximumPresentationCapabilities)
            )
        }
        let resources = prospectiveAuthorization.effectiveScope.resources
        guard resources.count <= Phase7Limits.maximumPresentationResources else {
            throw Phase7Failure.limitExceeded(
                field: .resources,
                limit: UInt64(Phase7Limits.maximumPresentationResources)
            )
        }
        guard challengeExpiresAt.value <= Phase7Limits.maximumEpochSecond else {
            throw Phase7Failure.make(.invalidTimeOrder, field: .challengeLifetime)
        }
        return Self(
            prospectiveAuthorization: prospectiveAuthorization,
            challengeExpiresAt: challengeExpiresAt
        )
    }
}
