private enum ConditionResult {
    case matched
    case notMatched
    case indeterminate
}

/// Stateless deterministic evaluation over one explicit snapshot and Phase 4 input.
public enum PolicyEvaluator: Sendable {
    /// Evaluates every rule and returns complete non-authoritative evidence.
    ///
    /// A missing policy, unknown version, retired policy, no-match, excess scope,
    /// or indeterminate condition returns `.deny`. No clock or ambient state is read.
    public static func evaluate(
        decisionID: DecisionID,
        input: EvaluationInput,
        snapshot: PolicySnapshot,
        hostCapabilityBoundary: HostCapabilityBoundary,
        policyID: PolicyID,
        policyVersion: PolicyVersion
    ) throws -> PolicyDecision {
        guard EvaluationInputValidator.isBound(input, to: hostCapabilityBoundary),
            snapshot.isBound(to: hostCapabilityBoundary)
        else {
            throw PolicyEvaluationError(reason: .hostAuthorityDomainMismatch, limit: nil)
        }
        guard input.version == .v1 else {
            throw PolicyEvaluationError(
                reason: .unsupportedEvaluationInputVersion,
                limit: nil
            )
        }
        let policy = snapshot.policy(id: policyID, version: policyVersion)
        let binding = PolicyDecisionBinding(
            snapshot: snapshot,
            policyID: policyID,
            policyVersion: policyVersion,
            policyDefinition: policy
        )
        guard let policy else {
            let reason: PolicyReasonCode =
                snapshot.policies.contains { $0.id == policyID }
                ? .policyUnknown : .policyMissing
            return decision(
                decisionID: decisionID,
                binding: binding,
                input: input,
                outcome: .deny,
                reasons: [reason]
            )
        }
        guard policy.lifecycle != .retired else {
            return decision(
                decisionID: decisionID,
                binding: binding,
                input: input,
                outcome: .deny,
                reasons: [.policyRetired]
            )
        }

        var matched: [PolicyRule] = []
        var indeterminate = false
        for rule in policy.rules {
            switch evaluate(rule.condition, input: input) {
            case .matched: matched.append(rule)
            case .notMatched: break
            case .indeterminate: indeterminate = true
            }
        }
        if indeterminate {
            return decision(
                decisionID: decisionID,
                binding: binding,
                input: input,
                outcome: .deny,
                reasons: [.conditionIndeterminate],
                matched: matched
            )
        }

        let denyMatched = matched.contains { $0.effect == .deny }
        let confirmationMatched = matched.contains { $0.effect == .requireConfirmation }
        let allowMatched = matched.contains { $0.effect == .allow }
        if denyMatched {
            return decision(
                decisionID: decisionID,
                binding: binding,
                input: input,
                outcome: .deny,
                reasons: [.denyRuleMatched],
                matched: matched
            )
        }

        let scopeRules = matched.filter { $0.effect != .deny }
        let constrained = constrain(input: input, by: scopeRules)
        let scopeEligible =
            constrained.capabilities == input.requestedScope.capabilityScope.capabilities
            && constrained.resources == input.requestedScope.resourceScope.resources
        guard scopeEligible else {
            var reasons: [PolicyReasonCode] = []
            if constrained.capabilities != input.requestedScope.capabilityScope.capabilities {
                reasons.append(.capabilityNotPermitted)
            }
            if constrained.resources != input.requestedScope.resourceScope.resources {
                reasons.append(.resourceNotPermitted)
            }
            return decision(
                decisionID: decisionID,
                binding: binding,
                input: input,
                outcome: .deny,
                reasons: reasons,
                matched: matched
            )
        }
        if confirmationMatched {
            return decision(
                decisionID: decisionID,
                binding: binding,
                input: input,
                outcome: .requireConfirmation,
                reasons: [.confirmationRuleMatched],
                matched: matched,
                constrained: constrained
            )
        }
        if allowMatched {
            return decision(
                decisionID: decisionID,
                binding: binding,
                input: input,
                outcome: .allow,
                reasons: [.allowRuleMatched],
                matched: matched,
                constrained: constrained
            )
        }
        return decision(
            decisionID: decisionID,
            binding: binding,
            input: input,
            outcome: .deny,
            reasons: [.noAllowRuleMatched],
            matched: matched
        )
    }

    private static func decision(
        decisionID: DecisionID,
        binding: PolicyDecisionBinding,
        input: EvaluationInput,
        outcome: PolicyOutcome,
        reasons: [PolicyReasonCode],
        matched: [PolicyRule] = [],
        constrained: (capabilities: [CapabilityID], resources: [ResourceID]) = ([], [])
    ) -> PolicyDecision {
        let ruleReasons = matched.map(\.reason)
        let orderedReasons = Array(Set(reasons + ruleReasons)).sorted {
            $0.deterministicOrder < $1.deterministicOrder
        }
        let obligations = Array(Set(matched.flatMap(\.obligations))).sorted {
            $0.deterministicKey < $1.deterministicKey
        }
        if orderedReasons.count > PolicyLimits.maximumReasonsPerDecision
            || matched.count > PolicyLimits.maximumMatchedRules
            || obligations.count > PolicyLimits.maximumObligationsPerDecision
        {
            return PolicyDecision.evaluated(
                id: decisionID,
                binding: binding,
                evaluationInput: input,
                outcome: .deny,
                reasons: [.policyLimitExceeded],
                matchedRuleIDs: matched.map(\.id).sorted(),
                constrainedCapabilities: [],
                constrainedResources: [],
                obligations: []
            )
        }
        return PolicyDecision.evaluated(
            id: decisionID,
            binding: binding,
            evaluationInput: input,
            outcome: outcome,
            reasons: orderedReasons,
            matchedRuleIDs: matched.map(\.id).sorted(),
            constrainedCapabilities: outcome == .deny ? [] : constrained.capabilities,
            constrainedResources: outcome == .deny ? [] : constrained.resources,
            obligations: obligations
        )
    }

    private static func constrain(
        input: EvaluationInput,
        by rules: [PolicyRule]
    ) -> (capabilities: [CapabilityID], resources: [ResourceID]) {
        var capabilities = input.requestedScope.capabilityScope.capabilities
        var resources = input.requestedScope.resourceScope.resources
        capabilities = capabilities.filter(input.hostAuthority.scope.capabilities.contains)
        resources = resources.filter(input.hostAuthority.scope.resources.contains)
        for rule in rules {
            guard let constraint = rule.constraints else {
                capabilities = []
                resources = []
                continue
            }
            capabilities = capabilities.filter(constraint.capabilities.contains)
            resources = resources.filter(constraint.resources.contains)
        }
        return (capabilities, resources)
    }

    private static func evaluate(
        _ condition: PolicyCondition,
        input: EvaluationInput
    ) -> ConditionResult {
        switch condition {
        case .predicate(let predicate): evaluate(predicate, input: input)
        case .all(let children):
            combine(children.map { evaluate($0, input: input) }, any: false)
        case .any(let children):
            combine(children.map { evaluate($0, input: input) }, any: true)
        }
    }

    /// Strict truth table: any indeterminate child makes either compound indeterminate.
    private static func combine(_ results: [ConditionResult], any: Bool) -> ConditionResult {
        if results.contains(where: { if case .indeterminate = $0 { true } else { false } }) {
            return .indeterminate
        }
        let matches = results.map { if case .matched = $0 { true } else { false } }
        return (any ? matches.contains(true) : matches.allSatisfy { $0 })
            ? .matched : .notMatched
    }

    private static func evaluate(
        _ predicate: PolicyPredicate,
        input: EvaluationInput
    ) -> ConditionResult {
        let definition = input.toolReference.definition
        let requestedCapabilities = input.requestedScope.capabilityScope.capabilities
        let requestedResources = input.requestedScope.resourceScope.resources
        switch predicate {
        case .exactToolID(let value): return result(definition.toolID == value)
        case .exactToolVersion(let value): return result(definition.version == value)
        case .exactDefinitionID(let value): return result(definition.id == value)
        case .exactRegistrySnapshot(let id, let version):
            return result(
                input.toolReference.snapshotID == id
                    && input.toolReference.snapshotVersion == version)
        case .lifecycleIs(let value): return result(definition.lifecycle == value)
        case .riskIs(let value): return result(definition.metadata.security.risk == value)
        case .sideEffectIs(let value):
            return result(definition.metadata.security.sideEffect == value)
        case .reversibilityIs(let value):
            return result(definition.metadata.security.reversibility == value)
        case .exactSubject(let value): return result(input.securityContext.subjectID == value)
        case .exactTenant(let value): return result(input.securityContext.tenantID == value)
        case .exactSession(let value):
            guard case .session(let actual) = input.securityContext.sessionBinding else {
                return .indeterminate
            }
            return result(actual == value)
        case .sessionIsIndependent:
            if case .sessionIndependent = input.securityContext.sessionBinding { return .matched }
            return .notMatched
        case .delegationPresent: return result(input.securityContext.delegationID != nil)
        case .exactDelegationID(let value):
            guard let actual = input.securityContext.delegationID else { return .indeterminate }
            return result(actual == value)
        case .assuranceIsOneOf(let values):
            return result(values.contains(input.securityContext.assurance))
        case .authenticationMethodIncludes(let value):
            return result(input.securityContext.authenticationMethods.contains(value))
        case .authenticationMethodsIncludeAll(let values):
            return result(values.allSatisfy(input.securityContext.authenticationMethods.contains))
        case .requestedCapabilitiesSubsetOf(let values):
            return result(requestedCapabilities.allSatisfy(values.contains))
        case .requestedCapabilitiesInclude(let values):
            return result(values.allSatisfy(requestedCapabilities.contains))
        case .intendedCapabilitiesInclude(let values):
            return result(
                values.allSatisfy(input.intent.scope.capabilityScope.capabilities.contains))
        case .exactRequestedResource(let value): return result(requestedResources == [value])
        case .requestedResourcesSubsetOf(let values):
            return result(requestedResources.allSatisfy(values.contains))
        case .requestedResourcesInclude(let values):
            return result(values.allSatisfy(requestedResources.contains))
        case .provenanceCoverageIs(let value): return result(input.provenance.coverage == value)
        case .provenanceContainsSource(let value):
            guard input.provenance.coverage == .represented else { return .indeterminate }
            return result(input.provenance.records.contains { $0.source == value })
        case .provenanceTrustIsOneOf(let values):
            guard input.provenance.coverage == .represented, !input.provenance.records.isEmpty
            else {
                return .indeterminate
            }
            return result(input.provenance.records.allSatisfy { values.contains($0.trust) })
        case .provenanceContainsTransformation(let value):
            guard input.provenance.coverage == .represented else { return .indeterminate }
            return result(input.provenance.records.contains { $0.transformations.contains(value) })
        case .provenanceContainsNoSemanticTransformation:
            guard input.provenance.coverage == .represented else { return .indeterminate }
            return result(
                input.provenance.records.allSatisfy {
                    !$0.transformations.contains(where: \.preventsTrustUpgrade)
                })
        case .influenceBoundaryCompletenessIs(let id, let value):
            guard
                let collection = input.influences.collections.first(where: { $0.boundaryID == id })
            else { return .indeterminate }
            return result(collection.completeness == value)
        case .allInfluenceBoundariesComplete:
            guard !input.influences.collections.isEmpty else { return .indeterminate }
            return result(input.influences.collections.allSatisfy { $0.completeness == .complete })
        case .influenceContainsKind(let value):
            return result(input.influences.records.contains { $0.kind == value })
        case .influenceContainsNoKind(let value):
            guard !input.influences.collections.isEmpty else { return .indeterminate }
            return result(!input.influences.records.contains { $0.kind == value })
        case .exactInfluenceBoundary(let value):
            return result(input.influences.collections.contains { $0.boundaryID == value })
        case .maximumInfluenceCount(let value):
            return result(input.influences.records.count <= value)
        case .evaluationTimeWithin(let value):
            return result(
                input.evaluationTime >= value.notBefore && input.evaluationTime < value.expiresAt)
        case .renewalGenerationIs(let value): return result(input.renewalGeneration == value)
        case .maximumIntentAge(let maximum):
            return ageResult(
                now: input.evaluationTime.value, issuedAt: input.intent.validity.issuedAt.value,
                maximum: maximum)
        case .maximumContextAge(let maximum):
            return ageResult(
                now: input.evaluationTime.value,
                issuedAt: input.securityContext.validity.issuedAt.value, maximum: maximum)
        }
    }

    private static func result(_ value: Bool) -> ConditionResult {
        value ? .matched : .notMatched
    }

    private static func ageResult(now: UInt64, issuedAt: UInt64, maximum: UInt64) -> ConditionResult
    {
        guard now >= issuedAt else { return .indeterminate }
        return result(now - issuedAt <= maximum)
    }
}
