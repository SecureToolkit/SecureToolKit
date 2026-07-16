/// Lifecycle of one immutable policy version in a published snapshot.
public enum PolicyLifecycleState: Sendable, Hashable {
    case active
    case deprecated
    case retired
}

/// The only three rule contributions and terminal decision outcomes.
public enum PolicyEffect: Sendable, Hashable {
    case deny
    case requireConfirmation
    case allow
}

/// Closed declarative requirements for later phases. They execute no behavior.
public enum PolicyObligation: Sendable, Hashable {
    case requireConfirmation
    /// Requires issuance no more than the stated seconds after evaluation.
    case maximumEvaluationAgeSeconds(UInt64)
    case requireCompleteInfluenceBoundary(CollectionBoundaryID)
    case requireSingleUseAuthorization
    case requireAuditEvent

    var deterministicKey: String {
        switch self {
        case .requireConfirmation: "0"
        case .maximumEvaluationAgeSeconds(let seconds): "1:\(seconds)"
        case .requireCompleteInfluenceBoundary(let id): "2:\(id.rawValue)"
        case .requireSingleUseAuthorization: "3"
        case .requireAuditEvent: "4"
        }
    }
}

/// Stable, closed, privacy-safe explanations for policy outcomes.
public enum PolicyReasonCode: String, Sendable, Hashable, CaseIterable {
    case policyMissing
    case policyUnknown
    case policyRetired
    case policyInvalid
    case noAllowRuleMatched
    case denyRuleMatched
    case confirmationRuleMatched
    case allowRuleMatched
    case conditionIndeterminate
    case unsupportedInputVersion
    case toolMismatch
    case lifecycleDenied
    case capabilityNotPermitted
    case resourceNotPermitted
    case assuranceInsufficient
    case authenticationMethodMissing
    case provenanceInsufficient
    case influenceIncomplete
    case influenceKindDenied
    case tenantMismatch
    case subjectMismatch
    case sessionMismatch
    case delegationRequired
    case evaluationTooOld
    case obligationUnsatisfiedAtPolicyStage
    case policyLimitExceeded

    var deterministicOrder: Int {
        Self.allCases.firstIndex(of: self) ?? Int.max
    }
}

/// Explicit upper bounds contributed by a rule. Empty sets mean permit nothing.
public struct PolicyScopeConstraint: Sendable, Hashable {
    /// Unique closed capability ceilings in exact deterministic order.
    public let capabilities: [CapabilityID]
    /// Unique exact resource ceilings in deterministic order.
    public let resources: [ResourceID]

    /// Validates explicit bounded ceilings; empty means permit nothing.
    public init(capabilities: [CapabilityID], resources: [ResourceID]) throws {
        guard capabilities.count <= PolicyLimits.maximumCapabilitiesPerConstraint else {
            throw PolicyPublicationError.make(
                .excessiveCapabilities,
                limit: PolicyLimits.maximumCapabilitiesPerConstraint
            )
        }
        guard resources.count <= PolicyLimits.maximumResourcesPerConstraint else {
            throw PolicyPublicationError.make(
                .excessiveResources,
                limit: PolicyLimits.maximumResourcesPerConstraint
            )
        }
        guard Set(capabilities).count == capabilities.count,
            Set(resources).count == resources.count
        else { throw PolicyPublicationError.make(.contradictoryRule) }
        for resource in resources {
            try Phase4Validation.validateLegacyIdentifier(resource.rawValue, field: .resources)
        }
        self.capabilities = capabilities.sorted { $0.rawValue < $1.rawValue }
        self.resources = resources.sorted { $0.rawValue < $1.rawValue }
    }
}

/// A closed predicate vocabulary over fields of one validated `EvaluationInput`.
public enum PolicyPredicate: Sendable, Hashable {
    case exactToolID(ToolID)
    case exactToolVersion(ToolVersion)
    case exactDefinitionID(ToolDefinitionID)
    case exactRegistrySnapshot(ToolRegistrySnapshotID, ToolRegistrySnapshotVersion)
    case lifecycleIs(ToolLifecycleState)
    case riskIs(ToolRiskClassification)
    case sideEffectIs(ToolSideEffectClassification)
    case reversibilityIs(ToolReversibilityClassification)
    case exactSubject(SubjectID)
    case exactTenant(TenantID)
    case exactSession(SessionID)
    case sessionIsIndependent
    case delegationPresent
    case exactDelegationID(DelegationID)
    case assuranceIsOneOf([AuthenticationAssurance])
    case authenticationMethodIncludes(AuthenticationMethod)
    case authenticationMethodsIncludeAll([AuthenticationMethod])
    case requestedCapabilitiesSubsetOf([CapabilityID])
    case requestedCapabilitiesInclude([CapabilityID])
    case intendedCapabilitiesInclude([CapabilityID])
    case exactRequestedResource(ResourceID)
    case requestedResourcesSubsetOf([ResourceID])
    case requestedResourcesInclude([ResourceID])
    case provenanceCoverageIs(ProvenanceCoverage)
    case provenanceContainsSource(ProvenanceSourceKind)
    case provenanceTrustIsOneOf([ValidatedProvenanceTrust])
    case provenanceContainsTransformation(ProvenanceTransformation)
    case provenanceContainsNoSemanticTransformation
    case influenceBoundaryCompletenessIs(CollectionBoundaryID, ValidatedInfluenceCompleteness)
    case allInfluenceBoundariesComplete
    case influenceContainsKind(InfluenceKind)
    case influenceContainsNoKind(InfluenceKind)
    case exactInfluenceBoundary(CollectionBoundaryID)
    case maximumInfluenceCount(Int)
    case evaluationTimeWithin(ValidityWindow)
    case renewalGenerationIs(IntentRenewalGeneration)
    case maximumIntentAge(UInt64)
    case maximumContextAge(UInt64)
}

/// A finite recursive condition. `not` is intentionally absent.
public indirect enum PolicyCondition: Sendable, Hashable {
    case all([PolicyCondition])
    case any([PolicyCondition])
    case predicate(PolicyPredicate)
}

/// One validated immutable rule contribution.
public struct PolicyRule: Sendable, Hashable {
    /// Exact identity within the containing policy version.
    public let id: PolicyRuleID
    /// The complete normalized bounded condition.
    public let condition: PolicyCondition
    /// This rule's closed contribution.
    public let effect: PolicyEffect
    /// Stable privacy-safe reason contributed when matched.
    public let reason: PolicyReasonCode
    /// Explicit ceiling required for every non-deny rule.
    public let constraints: PolicyScopeConstraint?
    /// Unique inert declarations in deterministic order.
    public let obligations: [PolicyObligation]

    /// Validates and normalizes one complete immutable rule.
    public init(
        id: PolicyRuleID,
        condition: PolicyCondition,
        effect: PolicyEffect,
        reason: PolicyReasonCode,
        constraints: PolicyScopeConstraint? = nil,
        obligations: [PolicyObligation] = []
    ) throws {
        guard obligations.count <= PolicyLimits.maximumObligationsPerRule else {
            throw PolicyPublicationError.make(
                .excessiveObligations,
                limit: PolicyLimits.maximumObligationsPerRule
            )
        }
        guard Set(obligations).count == obligations.count else {
            throw PolicyPublicationError.make(.duplicateObligation)
        }
        for obligation in obligations {
            if case .maximumEvaluationAgeSeconds(let seconds) = obligation {
                guard seconds > 0,
                    seconds <= PolicyLimits.maximumEvaluationAgeSeconds
                else {
                    throw PolicyPublicationError.make(.unsupportedObligation)
                }
            }
        }
        guard effect == .deny || constraints != nil else {
            throw PolicyPublicationError.make(.contradictoryRule)
        }
        self.id = id
        self.condition = try PolicyConditionValidator.normalized(condition)
        self.effect = effect
        self.reason = reason
        self.constraints = constraints
        self.obligations = obligations.sorted { $0.deterministicKey < $1.deterministicKey }
    }
}

/// One immutable, validated but unpublished policy definition.
public struct PolicyDefinition: Sendable, Hashable {
    /// Exact administrative policy identity.
    public let id: PolicyID
    /// Exact immutable policy generation.
    public let version: PolicyVersion
    /// Lifecycle eligibility within a snapshot.
    public let lifecycle: PolicyLifecycleState
    /// Unique validated rules in deterministic identity order.
    public let rules: [PolicyRule]

    /// Validates one bounded unpublished policy definition.
    public init(
        id: PolicyID,
        version: PolicyVersion,
        lifecycle: PolicyLifecycleState,
        rules: [PolicyRule]
    ) throws {
        guard !rules.isEmpty else { throw PolicyPublicationError.make(.emptyRuleSet) }
        guard rules.count <= PolicyLimits.maximumRulesPerPolicy else {
            throw PolicyPublicationError.make(
                .excessiveRules,
                limit: PolicyLimits.maximumRulesPerPolicy
            )
        }
        guard Set(rules.map(\.id)).count == rules.count else {
            throw PolicyPublicationError.make(.duplicateRule)
        }
        self.id = id
        self.version = version
        self.lifecycle = lifecycle
        self.rules = rules.sorted { $0.id < $1.id }
    }
}

enum PolicyConditionValidator {
    static func normalized(_ condition: PolicyCondition) throws -> PolicyCondition {
        var nodes = 0
        return try normalize(condition, depth: 1, nodes: &nodes)
    }

    private static func normalize(
        _ condition: PolicyCondition,
        depth: Int,
        nodes: inout Int
    ) throws -> PolicyCondition {
        guard depth <= PolicyLimits.maximumConditionDepth else {
            throw PolicyPublicationError.make(
                .excessiveDepth,
                limit: PolicyLimits.maximumConditionDepth
            )
        }
        nodes += 1
        guard nodes <= PolicyLimits.maximumConditionNodesPerRule else {
            throw PolicyPublicationError.make(
                .excessiveConditions,
                limit: PolicyLimits.maximumConditionNodesPerRule
            )
        }
        switch condition {
        case .predicate(let predicate):
            try validate(predicate)
            return .predicate(normalized(predicate))
        case .all(let children):
            return .all(try normalize(children, depth: depth, nodes: &nodes))
        case .any(let children):
            return .any(try normalize(children, depth: depth, nodes: &nodes))
        }
    }

    private static func normalize(
        _ children: [PolicyCondition],
        depth: Int,
        nodes: inout Int
    ) throws -> [PolicyCondition] {
        guard !children.isEmpty else { throw PolicyPublicationError.make(.invalidConditionTree) }
        guard children.count <= PolicyLimits.maximumChildrenPerCondition else {
            throw PolicyPublicationError.make(
                .excessiveChildren,
                limit: PolicyLimits.maximumChildrenPerCondition
            )
        }
        let normalized = try children.map {
            try normalize($0, depth: depth + 1, nodes: &nodes)
        }
        guard Set(normalized).count == normalized.count else {
            throw PolicyPublicationError.make(.invalidConditionTree)
        }
        return normalized.sorted { conditionKey($0) < conditionKey($1) }
    }

    private static func validate(_ predicate: PolicyPredicate) throws {
        switch predicate {
        case .assuranceIsOneOf(let values):
            guard !values.isEmpty else {
                throw PolicyPublicationError.make(.emptyPredicateOperand)
            }
            guard values.count <= 6, Set(values).count == values.count else {
                throw PolicyPublicationError.make(.contradictoryRule)
            }
        case .authenticationMethodsIncludeAll(let values):
            guard !values.isEmpty else {
                throw PolicyPublicationError.make(.emptyPredicateOperand)
            }
            guard values.count <= 6, Set(values).count == values.count else {
                throw PolicyPublicationError.make(.contradictoryRule)
            }
        case .requestedCapabilitiesSubsetOf(let values),
            .requestedCapabilitiesInclude(let values), .intendedCapabilitiesInclude(let values):
            guard !values.isEmpty else {
                throw PolicyPublicationError.make(.emptyPredicateOperand)
            }
            guard values.count <= PolicyLimits.maximumCapabilitiesPerConstraint,
                Set(values).count == values.count
            else { throw PolicyPublicationError.make(.excessiveCapabilities) }
        case .requestedResourcesSubsetOf(let values), .requestedResourcesInclude(let values):
            guard !values.isEmpty else {
                throw PolicyPublicationError.make(.emptyPredicateOperand)
            }
            guard values.count <= PolicyLimits.maximumResourcesPerConstraint,
                Set(values).count == values.count
            else { throw PolicyPublicationError.make(.excessiveResources) }
            for value in values {
                try Phase4Validation.validateLegacyIdentifier(value.rawValue, field: .resources)
            }
        case .provenanceTrustIsOneOf(let values):
            guard !values.isEmpty else {
                throw PolicyPublicationError.make(.emptyPredicateOperand)
            }
            guard values.count <= 3, Set(values).count == values.count else {
                throw PolicyPublicationError.make(.contradictoryRule)
            }
        case .maximumInfluenceCount(let value):
            guard value >= 0, value <= Phase4Limits.maximumInfluenceRecords else {
                throw PolicyPublicationError.make(.contradictoryRule)
            }
        default: break
        }
    }

    private static func normalized(_ predicate: PolicyPredicate) -> PolicyPredicate {
        switch predicate {
        case .assuranceIsOneOf(let values):
            .assuranceIsOneOf(values.sorted { assuranceOrder($0) < assuranceOrder($1) })
        case .authenticationMethodsIncludeAll(let values):
            .authenticationMethodsIncludeAll(
                values.sorted {
                    $0.deterministicOrder < $1.deterministicOrder
                })
        case .requestedCapabilitiesSubsetOf(let values):
            .requestedCapabilitiesSubsetOf(values.sorted { $0.rawValue < $1.rawValue })
        case .requestedCapabilitiesInclude(let values):
            .requestedCapabilitiesInclude(values.sorted { $0.rawValue < $1.rawValue })
        case .intendedCapabilitiesInclude(let values):
            .intendedCapabilitiesInclude(values.sorted { $0.rawValue < $1.rawValue })
        case .requestedResourcesSubsetOf(let values):
            .requestedResourcesSubsetOf(values.sorted { $0.rawValue < $1.rawValue })
        case .requestedResourcesInclude(let values):
            .requestedResourcesInclude(values.sorted { $0.rawValue < $1.rawValue })
        case .provenanceTrustIsOneOf(let values):
            .provenanceTrustIsOneOf(values.sorted { trustOrder($0) < trustOrder($1) })
        default: predicate
        }
    }

    private static func conditionKey(_ condition: PolicyCondition) -> String {
        switch condition {
        case .all(let children): "0[\(children.map(conditionKey).joined(separator: ","))]"
        case .any(let children): "1[\(children.map(conditionKey).joined(separator: ","))]"
        case .predicate(let predicate): "2:\(predicateKey(predicate))"
        }
    }

    private static func predicateKey(_ predicate: PolicyPredicate) -> String {
        switch predicate {
        case .exactToolID(let value): "00:\(value.rawValue)"
        case .exactToolVersion(let value): "01:\(value.generation)"
        case .exactDefinitionID(let value): "02:\(value.rawValue)"
        case .exactRegistrySnapshot(let id, let version): "03:\(id.rawValue):\(version.generation)"
        case .lifecycleIs(let value): "04:\(lifecycleOrder(value))"
        case .riskIs(let value): "05:\(riskOrder(value))"
        case .sideEffectIs(let value): "06:\(sideEffectOrder(value))"
        case .reversibilityIs(let value): "07:\(reversibilityOrder(value))"
        case .exactSubject(let value): "08:\(value.rawValue)"
        case .exactTenant(let value): "09:\(value.rawValue)"
        case .exactSession(let value): "10:\(value.rawValue)"
        case .sessionIsIndependent: "11"
        case .delegationPresent: "12"
        case .exactDelegationID(let value): "13:\(value.rawValue)"
        case .assuranceIsOneOf(let values):
            "14:\(values.map { String(assuranceOrder($0)) }.joined(separator: ","))"
        case .authenticationMethodIncludes(let value): "15:\(value.deterministicOrder)"
        case .authenticationMethodsIncludeAll(let values):
            "16:\(values.map { String($0.deterministicOrder) }.joined(separator: ","))"
        case .requestedCapabilitiesSubsetOf(let values):
            "17:\(values.map(\.rawValue).joined(separator: ","))"
        case .requestedCapabilitiesInclude(let values):
            "18:\(values.map(\.rawValue).joined(separator: ","))"
        case .intendedCapabilitiesInclude(let values):
            "19:\(values.map(\.rawValue).joined(separator: ","))"
        case .exactRequestedResource(let value): "20:\(value.rawValue)"
        case .requestedResourcesSubsetOf(let values):
            "21:\(values.map(\.rawValue).joined(separator: ","))"
        case .requestedResourcesInclude(let values):
            "22:\(values.map(\.rawValue).joined(separator: ","))"
        case .provenanceCoverageIs(let value): "23:\(coverageOrder(value))"
        case .provenanceContainsSource(let value): "24:\(value.deterministicOrder)"
        case .provenanceTrustIsOneOf(let values):
            "25:\(values.map { String(trustOrder($0)) }.joined(separator: ","))"
        case .provenanceContainsTransformation(let value): "26:\(transformationOrder(value))"
        case .provenanceContainsNoSemanticTransformation: "27"
        case .influenceBoundaryCompletenessIs(let id, let value):
            "28:\(id.rawValue):\(completenessOrder(value))"
        case .allInfluenceBoundariesComplete: "29"
        case .influenceContainsKind(let value): "30:\(influenceOrder(value))"
        case .influenceContainsNoKind(let value): "31:\(influenceOrder(value))"
        case .exactInfluenceBoundary(let value): "32:\(value.rawValue)"
        case .maximumInfluenceCount(let value): "33:\(value)"
        case .evaluationTimeWithin(let value):
            "34:\(value.issuedAt.value):\(value.notBefore.value):\(value.expiresAt.value)"
        case .renewalGenerationIs(let value): "35:\(value.generation)"
        case .maximumIntentAge(let value): "36:\(value)"
        case .maximumContextAge(let value): "37:\(value)"
        }
    }
}

extension PolicyCondition {
    var aggregateNodeCount: Int {
        switch self {
        case .predicate: 1
        case .all(let children), .any(let children):
            1 + children.reduce(0) { $0 + $1.aggregateNodeCount }
        }
    }
}

private func assuranceOrder(_ value: AuthenticationAssurance) -> UInt8 {
    switch value {
    case .unknown: 0
    case .unauthenticated: 1
    case .singleFactor: 2
    case .multiFactor: 3
    case .phishingResistant: 4
    case .hardwareBound: 5
    }
}

private func trustOrder(_ value: ValidatedProvenanceTrust) -> UInt8 {
    switch value {
    case .unknown: 0
    case .untrusted: 1
    case .hostVerified: 2
    }
}

private func lifecycleOrder(_ value: ToolLifecycleState) -> UInt8 {
    switch value {
    case .active: 0
    case .deprecated: 1
    case .retired: 2
    }
}

private func riskOrder(_ value: ToolRiskClassification) -> UInt8 {
    switch value {
    case .low: 0
    case .moderate: 1
    case .high: 2
    case .critical: 3
    }
}

private func sideEffectOrder(_ value: ToolSideEffectClassification) -> UInt8 {
    switch value {
    case .readOnly: 0
    case .reversibleMutation: 1
    case .irreversibleMutation: 2
    case .externalCommunication: 3
    case .financial: 4
    }
}

private func reversibilityOrder(_ value: ToolReversibilityClassification) -> UInt8 {
    switch value {
    case .notApplicable: 0
    case .reversible: 1
    case .compensatable: 2
    case .irreversible: 3
    }
}

private func coverageOrder(_ value: ProvenanceCoverage) -> UInt8 {
    switch value {
    case .unknown: 0
    case .represented: 1
    }
}

private func transformationOrder(_ value: ProvenanceTransformation) -> UInt8 {
    switch value {
    case .extracted: 0
    case .filtered: 1
    case .redacted: 2
    case .summarized: 3
    case .translated: 4
    case .generatedByModel: 5
    case .combined: 6
    }
}

private func completenessOrder(_ value: ValidatedInfluenceCompleteness) -> UInt8 {
    switch value {
    case .unknown: 0
    case .partial: 1
    case .complete: 2
    }
}

private func influenceOrder(_ value: InfluenceKind) -> UInt8 {
    switch value {
    case .unknown: 0
    case .userPrompt: 1
    case .systemInstruction: 2
    case .retrievedContent: 3
    case .email: 4
    case .document: 5
    case .toolOutput: 6
    case .modelOutput: 7
    case .memory: 8
    case .applicationState: 9
    case .externalEvent: 10
    }
}
