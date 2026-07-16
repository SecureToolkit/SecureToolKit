/// Explicit untrusted effect classifications requested for one evaluation.
///
/// The host proposes this bounded data from its validated tool contract. It is
/// checked against intent, definition maximums, authenticated host authority,
/// and exact argument-derived resources. It is not a grant or authorization.
public struct EvaluationScopeClaim: Sendable, Hashable {
    /// The exact requested capability classifications.
    public let capabilityScope: IntentCapabilityScope
    /// The exact requested resource identifiers.
    public let resourceScope: IntentResourceScope

    /// Creates bounded classification data without granting authority.
    public init(
        capabilityScope: IntentCapabilityScope,
        resourceScope: IntentResourceScope
    ) {
        self.capabilityScope = capabilityScope
        self.resourceScope = resourceScope
    }
}

/// The complete immutable Phase 4 input for future deterministic policy evaluation.
///
/// There is no public initializer. This value binds one exact canonical request,
/// authenticated intent, security context, provenance set, influence set,
/// explicit requested scope, applicable attestations, versions, renewal, and
/// evaluation time. It does not allow, deny, authorize, confirm, or execute.
public struct EvaluationInput: Sendable, Hashable {
    /// The exact understood Phase 4 input format.
    public let version: EvaluationInputVersion
    /// The exact Phase 3 canonical request, including registry and schema bindings.
    public let canonicalRequest: CanonicalRequest
    /// The exact immutable registry resolution matching the canonical request.
    public let toolReference: ToolDefinitionReference
    /// The authenticated host authority and opaque capability boundary binding.
    public let hostAuthority: HostAuthority
    /// Distinct role-specific authorities participating in this exact input.
    public let hostAuthorities: [HostAuthority]
    /// The validated host-originated structured intent.
    public let intent: UserIntentEnvelope
    /// The validated host-attested security context.
    public let securityContext: SecurityContext
    /// The requested bounded capability and resource classifications.
    public let requestedScope: EvaluationScopeClaim
    /// The validated provenance set; missing input remains unknown.
    public let provenance: ValidatedProvenanceSet
    /// The validated influence graph and boundary-local completeness states.
    public let influences: ValidatedInfluenceSet
    /// Unique applicable host attestations in deterministic ID order.
    public let attestations: [ValidatedHostAttestation]
    /// The explicit host-supplied comparison time used for this construction.
    public let evaluationTime: EpochSeconds
    /// The exact renewal generation required by this evaluation.
    public let renewalGeneration: IntentRenewalGeneration

    private init(
        version: EvaluationInputVersion,
        canonicalRequest: CanonicalRequest,
        toolReference: ToolDefinitionReference,
        intent: UserIntentEnvelope,
        securityContext: SecurityContext,
        requestedScope: EvaluationScopeClaim,
        provenance: ValidatedProvenanceSet,
        influences: ValidatedInfluenceSet,
        attestations: [ValidatedHostAttestation],
        hostAuthorities: [HostAuthority],
        evaluationTime: EpochSeconds,
        renewalGeneration: IntentRenewalGeneration
    ) {
        self.version = version
        self.canonicalRequest = canonicalRequest
        self.toolReference = toolReference
        hostAuthority = securityContext.authenticationAttestation.hostAuthority
        self.hostAuthorities = hostAuthorities
        self.intent = intent
        self.securityContext = securityContext
        self.requestedScope = requestedScope
        self.provenance = provenance
        self.influences = influences
        self.attestations = attestations
        self.evaluationTime = evaluationTime
        self.renewalGeneration = renewalGeneration
    }

    fileprivate static func validated(
        version: EvaluationInputVersion,
        canonicalRequest: CanonicalRequest,
        lookup: ToolLookupResult,
        intent: UserIntentEnvelope,
        securityContext: SecurityContext,
        requestedScope: EvaluationScopeClaim,
        provenance: ValidatedProvenanceSet,
        influences: ValidatedInfluenceSet,
        attestations: [ValidatedHostAttestation],
        hostAuthorities: [HostAuthority],
        evaluationTime: EpochSeconds,
        renewalGeneration: IntentRenewalGeneration
    ) -> EvaluationInput {
        EvaluationInput(
            version: version,
            canonicalRequest: canonicalRequest,
            toolReference: lookup.reference,
            intent: intent,
            securityContext: securityContext,
            requestedScope: requestedScope,
            provenance: provenance,
            influences: influences,
            attestations: attestations,
            hostAuthorities: hostAuthorities,
            evaluationTime: evaluationTime,
            renewalGeneration: renewalGeneration
        )
    }
}

/// Pure deterministic construction of complete Phase 4 evaluation inputs.
public enum EvaluationInputValidator: Sendable {
    /// Validates every exact identity, scope, freshness, renewal, and lineage binding.
    ///
    /// Any mismatch throws a typed error and returns no partial value. The method
    /// reads no clock or ambient state and implements no policy or authorization.
    public static func validate(
        version: EvaluationInputVersion,
        canonicalRequest: CanonicalRequest,
        lookup: ToolLookupResult,
        intent: UserIntentEnvelope,
        securityContext: SecurityContext,
        requestedScope: EvaluationScopeClaim,
        provenance: ValidatedProvenanceSet,
        influences: ValidatedInfluenceSet,
        hostCapabilityBoundary: HostCapabilityBoundary,
        evaluationTime: EpochSeconds,
        renewalGeneration: IntentRenewalGeneration
    ) throws -> EvaluationInput {
        guard requestMatchesLookup(canonicalRequest, lookup: lookup) else {
            throw Phase4Error.make(.requestMismatch, field: .evaluationInput)
        }
        guard canonicalRequest.proposalAssessment.isBound(to: hostCapabilityBoundary),
            provenance.proposalAssessment == canonicalRequest.proposalAssessment,
            influences.proposalAssessment == canonicalRequest.proposalAssessment
        else {
            throw Phase4Error.make(.proposalAssessmentMismatch, field: .proposalAssessment)
        }
        guard intent.subjectID == securityContext.subjectID else {
            throw Phase4Error.make(.subjectMismatch, field: .subject)
        }
        guard intent.tenantID == securityContext.tenantID else {
            throw Phase4Error.make(.tenantMismatch, field: .tenant)
        }
        guard intent.sessionBinding == securityContext.sessionBinding else {
            throw Phase4Error.make(.sessionMismatch, field: .session)
        }
        guard intent.renewalGeneration == renewalGeneration else {
            throw Phase4Error.make(.renewalMismatch, field: .validity)
        }
        try Phase4Validation.validate(intent.validity, at: evaluationTime)
        try Phase4Validation.validate(securityContext.validity, at: evaluationTime)
        try validateIntentTarget(
            intent.scope.target,
            canonicalRequest: canonicalRequest,
            lookup: lookup
        )
        try validateRequestedScope(
            requestedScope,
            intent: intent,
            definition: lookup.definition,
            canonicalRequest: canonicalRequest,
            hostAuthority: securityContext.authenticationAttestation.hostAuthority
        )

        let scope = HostAttestationScope(
            subjectID: intent.subjectID,
            tenantID: intent.tenantID,
            sessionBinding: intent.sessionBinding
        )
        guard provenance.scope == scope else {
            throw Phase4Error.make(.attestationScopeMismatch, field: .provenance)
        }
        guard influences.scope == scope else {
            throw Phase4Error.make(.attestationScopeMismatch, field: .influence)
        }

        let attestations = try applicableAttestations(
            intent: intent,
            securityContext: securityContext,
            provenance: provenance,
            influences: influences,
            evaluationTime: evaluationTime
        )
        let hostAuthority = securityContext.authenticationAttestation.hostAuthority
        guard hostAuthority.isBound(to: hostCapabilityBoundary),
            attestations.allSatisfy({
                $0.hostAuthority.isBound(to: hostCapabilityBoundary)
                    && $0.hostAuthority.scope == hostAuthority.scope
            })
        else {
            throw Phase4Error.make(.invalidHostAuthority, field: .hostAuthority)
        }
        var roleIssuers: [HostAttestationRole: HostAuthorityID] = [:]
        for attestation in attestations {
            if let existing = roleIssuers[attestation.role] {
                guard existing == attestation.hostAuthority.id else {
                    throw Phase4Error.make(.duplicateRoleAuthority, field: .hostAuthority)
                }
            } else {
                roleIssuers[attestation.role] = attestation.hostAuthority.id
            }
        }
        var hostAuthorities: [HostAuthority] = []
        for attestation in attestations {
            if let existing = hostAuthorities.first(where: { $0.id == attestation.hostAuthority.id }
            ) {
                guard existing == attestation.hostAuthority else {
                    throw Phase4Error.make(.invalidHostAuthority, field: .hostAuthority)
                }
            } else {
                hostAuthorities.append(attestation.hostAuthority)
            }
        }
        hostAuthorities.sort { $0.id < $1.id }
        return EvaluationInput.validated(
            version: version,
            canonicalRequest: canonicalRequest,
            lookup: lookup,
            intent: intent,
            securityContext: securityContext,
            requestedScope: requestedScope,
            provenance: provenance,
            influences: influences,
            attestations: attestations,
            hostAuthorities: hostAuthorities,
            evaluationTime: evaluationTime,
            renewalGeneration: renewalGeneration
        )
    }

    static func isBound(
        _ input: EvaluationInput,
        to capabilityBoundary: HostCapabilityBoundary
    ) -> Bool {
        input.canonicalRequest.proposalAssessment.isBound(to: capabilityBoundary)
            && input.hostAuthorities.allSatisfy({ $0.isBound(to: capabilityBoundary) })
    }

    private static func validateIntentTarget(
        _ target: IntentTarget,
        canonicalRequest: CanonicalRequest,
        lookup: ToolLookupResult
    ) throws {
        switch target {
        case .exactRequest(let boundRequest):
            guard boundRequest == canonicalRequest else {
                throw Phase4Error.make(.requestMismatch, field: .intentScope)
            }
        case .boundedTool(let reference):
            guard reference == lookup.reference else {
                throw Phase4Error.make(.requestMismatch, field: .intentScope)
            }
        }
    }

    private static func validateRequestedScope(
        _ requested: EvaluationScopeClaim,
        intent: UserIntentEnvelope,
        definition: ToolDefinition,
        canonicalRequest: CanonicalRequest,
        hostAuthority: HostAuthority
    ) throws {
        let intendedCapabilities = intent.scope.capabilityScope.capabilities
        let maximumCapabilities = definition.maximumCapabilities.map(\.id)
        guard
            requested.capabilityScope.capabilities.allSatisfy(
                intendedCapabilities.contains
            ),
            requested.capabilityScope.capabilities.allSatisfy(
                maximumCapabilities.contains
            ),
            requested.capabilityScope.capabilities.allSatisfy(
                hostAuthority.scope.capabilities.contains
            )
        else {
            throw Phase4Error.make(.capabilityScopeMismatch, field: .capabilities)
        }
        let intendedResources = intent.scope.resourceScope.resources
        guard requested.resourceScope.resources.allSatisfy(intendedResources.contains),
            requested.resourceScope.resources.allSatisfy(hostAuthority.scope.resources.contains),
            requested.resourceScope.resources == canonicalRequest.boundResources
        else {
            throw Phase4Error.make(.resourceScopeMismatch, field: .resources)
        }
    }

    private static func applicableAttestations(
        intent: UserIntentEnvelope,
        securityContext: SecurityContext,
        provenance: ValidatedProvenanceSet,
        influences: ValidatedInfluenceSet,
        evaluationTime: EpochSeconds
    ) throws -> [ValidatedHostAttestation] {
        var values = [intent.attestation, securityContext.authenticationAttestation]
        if let delegation = securityContext.delegationAttestation {
            values.append(delegation)
        }
        for record in provenance.records {
            if let attestation = record.attestation {
                values.append(attestation)
            }
        }
        for collection in influences.collections {
            if let attestation = collection.attestation {
                values.append(attestation)
            }
        }
        var unique: [ValidatedHostAttestation] = []
        for value in values {
            try Phase4Validation.validate(value.validity, at: evaluationTime)
            if let existing = unique.first(where: { $0.id == value.id }) {
                guard existing == value else {
                    throw Phase4Error.make(.invalidAttestation, field: .attestation)
                }
            } else {
                unique.append(value)
            }
        }
        guard unique.count <= Phase4Limits.maximumAttestations else {
            throw Phase4Error.make(
                .resourceLimitExceeded,
                field: .attestation,
                limit: Phase4Limits.maximumAttestations
            )
        }
        return unique.sorted { $0.id < $1.id }
    }
}
