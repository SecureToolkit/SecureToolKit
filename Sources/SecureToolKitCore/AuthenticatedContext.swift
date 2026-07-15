/// A closed host-attested authentication-assurance classification.
///
/// Categories are intentionally unordered: SecureToolKit does not infer that
/// one method satisfies another. `unknown` remains explicit for future policy.
public enum AuthenticationAssurance: Sendable, Hashable {
    /// The host cannot establish an understood assurance classification.
    case unknown
    /// The host explicitly reports no authenticated user assurance.
    case unauthenticated
    /// The host classifies the authentication as one factor.
    case singleFactor
    /// The host classifies the authentication as multiple factors.
    case multiFactor
    /// The host classifies the authentication as phishing resistant.
    case phishingResistant
    /// The host classifies the authentication as hardware bound.
    case hardwareBound
}

/// A closed descriptive classification of an authentication method.
///
/// These host-attested categories contain no credential or secret and have no
/// ranking semantics in Phase 4.
public enum AuthenticationMethod: Sendable, Hashable {
    /// The method is not understood by this library version.
    case unknown
    /// A knowledge factor was used.
    case knowledgeFactor
    /// A possession factor was used.
    case possessionFactor
    /// An inherence factor was used.
    case inherenceFactor
    /// A federated authentication assertion was used.
    case federated
    /// A hardware-backed authenticator was reported by the host.
    case hardwareAuthenticator

    var deterministicOrder: UInt8 {
        switch self {
        case .unknown: 0
        case .knowledgeFactor: 1
        case .possessionFactor: 2
        case .inherenceFactor: 3
        case .federated: 4
        case .hardwareAuthenticator: 5
        }
    }
}

/// Raw host-supplied facts proposed for a validated `SecurityContext`.
///
/// This claim is not authenticated by construction. It contains no credential,
/// secret, model content, policy result, or executable behavior. A matching
/// authentication-role attestation is mandatory for controlled validation.
public struct SecurityContextClaim: Sendable, Hashable {
    /// The exact context identity.
    public let id: ContextID
    /// The closed context representation version.
    public let version: SecurityContextVersion
    /// The claimed authenticated subject.
    public let subjectID: SubjectID
    /// The claimed tenant boundary.
    public let tenantID: TenantID
    /// The exact session or explicit session-independent state.
    public let sessionBinding: SecuritySessionBinding
    /// The claimed host-classified assurance category.
    public let assurance: AuthenticationAssurance
    /// The claimed authentication-method classifications.
    public let authenticationMethods: [AuthenticationMethod]
    /// An optional exact delegated-authority reference.
    public let delegationID: DelegationID?
    /// The explicit claimed validity interval.
    public let validity: ValidityWindow
    /// The required authentication attestation reference.
    public let authenticationAttestationID: HostAttestationID

    /// Creates raw context facts without authenticating them.
    public init(
        id: ContextID,
        version: SecurityContextVersion,
        subjectID: SubjectID,
        tenantID: TenantID,
        sessionBinding: SecuritySessionBinding,
        assurance: AuthenticationAssurance,
        authenticationMethods: [AuthenticationMethod],
        delegationID: DelegationID?,
        validity: ValidityWindow,
        authenticationAttestationID: HostAttestationID
    ) {
        self.id = id
        self.version = version
        self.subjectID = subjectID
        self.tenantID = tenantID
        self.sessionBinding = sessionBinding
        self.assurance = assurance
        self.authenticationMethods = authenticationMethods
        self.delegationID = delegationID
        self.validity = validity
        self.authenticationAttestationID = authenticationAttestationID
    }
}

/// The exact security-context value carried by authentication evidence.
///
/// This immutable structural binding excludes the attestation reference itself
/// and contains no credential. It is created from a raw context claim so later
/// validation can reject same-ID value substitution without hashing.
public struct SecurityContextAttestationBinding: Sendable, Hashable {
    /// The exact context identity.
    public let id: ContextID
    /// The exact context version.
    public let version: SecurityContextVersion
    /// The exact assurance classification.
    public let assurance: AuthenticationAssurance
    /// Authentication methods in the claim's exact order.
    public let authenticationMethods: [AuthenticationMethod]
    /// The optional exact delegation reference.
    public let delegationID: DelegationID?
    /// The exact context validity interval.
    public let validity: ValidityWindow

    fileprivate init(claim: SecurityContextClaim) {
        id = claim.id
        version = claim.version
        assurance = claim.assurance
        authenticationMethods = claim.authenticationMethods
        delegationID = claim.delegationID
        validity = claim.validity
    }
}

extension SecurityContextClaim {
    /// Returns the exact non-cryptographic value binding for host evidence.
    public var attestationBinding: SecurityContextAttestationBinding {
        SecurityContextAttestationBinding(claim: self)
    }
}

/// A controlled host-attested snapshot of authenticated security facts.
///
/// There is no public initializer. `SecurityContextValidator` requires exact,
/// fresh authentication evidence and delegation evidence when applicable. The
/// result is an input fact for future policy, not authority or authorization.
public struct SecurityContext: Sendable, Hashable {
    /// The exact validated context identity.
    public let id: ContextID
    /// The exact understood context version.
    public let version: SecurityContextVersion
    /// The host-attested subject binding.
    public let subjectID: SubjectID
    /// The host-attested tenant binding.
    public let tenantID: TenantID
    /// The host-attested session state.
    public let sessionBinding: SecuritySessionBinding
    /// The host-attested, unordered assurance category.
    public let assurance: AuthenticationAssurance
    /// Unique authentication methods in deterministic order.
    public let authenticationMethods: [AuthenticationMethod]
    /// The optional exact delegated-authority reference.
    public let delegationID: DelegationID?
    /// The explicit context validity interval.
    public let validity: ValidityWindow
    /// The exact validated authentication evidence.
    public let authenticationAttestation: ValidatedHostAttestation
    /// The matching delegation evidence when delegation is present.
    public let delegationAttestation: ValidatedHostAttestation?

    private init(
        claim: SecurityContextClaim,
        methods: [AuthenticationMethod],
        authenticationAttestation: ValidatedHostAttestation,
        delegationAttestation: ValidatedHostAttestation?
    ) {
        id = claim.id
        version = claim.version
        subjectID = claim.subjectID
        tenantID = claim.tenantID
        sessionBinding = claim.sessionBinding
        assurance = claim.assurance
        authenticationMethods = methods
        delegationID = claim.delegationID
        validity = claim.validity
        self.authenticationAttestation = authenticationAttestation
        self.delegationAttestation = delegationAttestation
    }

    fileprivate static func validated(
        claim: SecurityContextClaim,
        methods: [AuthenticationMethod],
        authenticationAttestation: ValidatedHostAttestation,
        delegationAttestation: ValidatedHostAttestation?
    ) -> SecurityContext {
        SecurityContext(
            claim: claim,
            methods: methods,
            authenticationAttestation: authenticationAttestation,
            delegationAttestation: delegationAttestation
        )
    }
}

/// Deterministic controlled construction of host-attested security contexts.
public enum SecurityContextValidator: Sendable {
    /// Validates identity, freshness, role, scope, methods, and delegation.
    public static func validate(
        _ claim: SecurityContextClaim,
        attestations: [ValidatedHostAttestation],
        evaluationTime: EpochSeconds
    ) throws -> SecurityContext {
        try validateScopeIdentifiers(
            subjectID: claim.subjectID,
            tenantID: claim.tenantID,
            sessionBinding: claim.sessionBinding
        )
        try Phase4Validation.validate(claim.validity, at: evaluationTime)
        guard
            claim.authenticationMethods.count <= Phase4Limits.maximumAuthenticationMethods
        else {
            throw Phase4Error.make(
                .resourceLimitExceeded,
                field: .attestation,
                limit: Phase4Limits.maximumAuthenticationMethods
            )
        }
        var methods: [AuthenticationMethod] = []
        for method in claim.authenticationMethods {
            guard !methods.contains(method) else {
                throw Phase4Error.make(.invalidSecurityContext, field: .attestation)
            }
            methods.append(method)
        }
        methods.sort { $0.deterministicOrder < $1.deterministicOrder }

        let scope = HostAttestationScope(
            subjectID: claim.subjectID,
            tenantID: claim.tenantID,
            sessionBinding: claim.sessionBinding
        )
        let authentication = try attestations.exactAttestation(
            id: claim.authenticationAttestationID,
            fact: .securityContext(claim.attestationBinding),
            scope: scope,
            at: evaluationTime
        )
        guard authentication.role == .authenticationAuthority else {
            throw Phase4Error.make(.attestationRoleMismatch, field: .attestation)
        }

        let delegation: ValidatedHostAttestation?
        if let delegationID = claim.delegationID {
            guard
                let match = attestations.first(where: {
                    $0.fact == .delegation(delegationID) && $0.scope == scope
                })
            else {
                throw Phase4Error.make(.delegationMismatch, field: .delegation)
            }
            try Phase4Validation.validate(match.validity, at: evaluationTime)
            guard match.role == .delegationAuthority else {
                throw Phase4Error.make(.attestationRoleMismatch, field: .delegation)
            }
            delegation = match
        } else {
            delegation = nil
        }

        return SecurityContext.validated(
            claim: claim,
            methods: methods,
            authenticationAttestation: authentication,
            delegationAttestation: delegation
        )
    }
}

/// A bounded, nonempty set of capabilities explicitly intended by the user.
///
/// This scope is not a grant. Final intersection and policy semantics remain
/// Phase 5; Phase 4 only prevents exceeding a registered definition maximum.
public struct IntentCapabilityScope: Sendable, Hashable {
    /// Unique capability identifiers in deterministic exact order.
    public let capabilities: [CapabilityID]

    /// Validates a nonempty, duplicate-free, bounded intended set.
    public init(capabilities: [CapabilityID]) throws {
        guard !capabilities.isEmpty else {
            throw Phase4Error.make(.invalidIntent, field: .capabilities)
        }
        guard capabilities.count <= Phase4Limits.maximumIntentCapabilities else {
            throw Phase4Error.make(
                .resourceLimitExceeded,
                field: .capabilities,
                limit: Phase4Limits.maximumIntentCapabilities
            )
        }
        var unique: [CapabilityID] = []
        for capability in capabilities {
            guard !unique.contains(capability) else {
                throw Phase4Error.make(.invalidIntent, field: .capabilities)
            }
            unique.append(capability)
        }
        self.capabilities = unique.sorted { $0.rawValue < $1.rawValue }
    }
}

/// A bounded, nonempty exact resource scope explicitly intended by the user.
///
/// Resource identifiers are scaffolding references, not entitlements, policy
/// predicates, wildcards, or proof that a resource exists.
public struct IntentResourceScope: Sendable, Hashable {
    /// Unique exact resources in deterministic identifier order.
    public let resources: [ResourceID]

    /// Validates exact bounded resources without normalization or wildcard syntax.
    public init(resources: [ResourceID]) throws {
        guard !resources.isEmpty else {
            throw Phase4Error.make(.invalidIntent, field: .resources)
        }
        guard resources.count <= Phase4Limits.maximumIntentResources else {
            throw Phase4Error.make(
                .resourceLimitExceeded,
                field: .resources,
                limit: Phase4Limits.maximumIntentResources
            )
        }
        var unique: [ResourceID] = []
        for resource in resources {
            try Phase4Validation.validateLegacyIdentifier(resource.rawValue, field: .resources)
            guard !unique.contains(resource) else {
                throw Phase4Error.make(.invalidIntent, field: .resources)
            }
            unique.append(resource)
        }
        self.resources = unique.sorted { $0.rawValue < $1.rawValue }
    }
}

/// The conservative structured target of explicit user intent.
///
/// There is no general, wildcard, semantic-text, or all-tools target.
public enum IntentTarget: Sendable, Hashable {
    /// Binds intent to one exact Phase 3 canonical request.
    case exactRequest(CanonicalRequest)
    /// Binds intent to one exact snapshot and immutable tool definition.
    case boundedTool(ToolDefinitionReference)
}

/// A structured, nonempty intent scope with no permissive defaults.
public struct IntentScope: Sendable, Hashable {
    /// The exact request or exact registered tool target.
    public let target: IntentTarget
    /// The maximum capability classifications the user intended.
    public let capabilityScope: IntentCapabilityScope
    /// The exact resources the user intended.
    public let resourceScope: IntentResourceScope

    /// Creates explicit scope data; it does not authenticate intent or grant authority.
    public init(
        target: IntentTarget,
        capabilityScope: IntentCapabilityScope,
        resourceScope: IntentResourceScope
    ) {
        self.target = target
        self.capabilityScope = capabilityScope
        self.resourceScope = resourceScope
    }
}

/// A positive host-controlled renewal generation for one logical intent.
public struct IntentRenewalGeneration: Sendable, Hashable, Comparable {
    /// The exact positive generation.
    public let generation: UInt64

    /// Rejects zero; renewal never falls back to an implicit generation.
    public init(_ generation: UInt64) throws {
        guard generation > 0 else {
            throw Phase4Error.make(.invalidIntent, field: .validity)
        }
        self.generation = generation
    }

    /// Compares generations numerically.
    public static func < (
        lhs: IntentRenewalGeneration,
        rhs: IntentRenewalGeneration
    ) -> Bool {
        lhs.generation < rhs.generation
    }
}

/// Raw host-captured structured intent awaiting attestation validation.
///
/// It is not authoritative merely because a caller constructs it. The optional
/// display summary is printable ASCII and never defines scope or participates in
/// matching. A model must not be routed to the controlled intent validator.
public struct UserIntentClaim: Sendable, Hashable {
    /// The exact claimed intent identity.
    public let id: IntentID
    /// The closed structured intent version.
    public let version: IntentVersion
    /// The claimed subject.
    public let subjectID: SubjectID
    /// The claimed tenant.
    public let tenantID: TenantID
    /// The claimed exact session state.
    public let sessionBinding: SecuritySessionBinding
    /// The complete authoritative structured scope claim.
    public let scope: IntentScope
    /// The explicit claimed validity interval.
    public let validity: ValidityWindow
    /// The exact renewal generation.
    public let renewalGeneration: IntentRenewalGeneration
    /// The required intent-capture attestation reference.
    public let attestationID: HostAttestationID
    /// Optional non-authoritative safe display text.
    public let displaySummary: String?

    /// Creates raw intent data without authenticating it.
    public init(
        id: IntentID,
        version: IntentVersion,
        subjectID: SubjectID,
        tenantID: TenantID,
        sessionBinding: SecuritySessionBinding,
        scope: IntentScope,
        validity: ValidityWindow,
        renewalGeneration: IntentRenewalGeneration,
        attestationID: HostAttestationID,
        displaySummary: String? = nil
    ) {
        self.id = id
        self.version = version
        self.subjectID = subjectID
        self.tenantID = tenantID
        self.sessionBinding = sessionBinding
        self.scope = scope
        self.validity = validity
        self.renewalGeneration = renewalGeneration
        self.attestationID = attestationID
        self.displaySummary = displaySummary
    }
}

/// The exact structured intent value carried by intent-capture evidence.
///
/// It excludes only the attestation reference and display-only summary. Exact
/// structural equality prevents same-ID target, scope, freshness, or renewal
/// substitution without introducing hashing.
public struct UserIntentAttestationBinding: Sendable, Hashable {
    /// The exact intent identity.
    public let id: IntentID
    /// The exact intent version.
    public let version: IntentVersion
    /// The complete authoritative structured intent scope.
    public let scope: IntentScope
    /// The exact intent validity interval.
    public let validity: ValidityWindow
    /// The exact renewal generation.
    public let renewalGeneration: IntentRenewalGeneration

    fileprivate init(claim: UserIntentClaim) {
        id = claim.id
        version = claim.version
        scope = claim.scope
        validity = claim.validity
        renewalGeneration = claim.renewalGeneration
    }
}

extension UserIntentClaim {
    /// Returns the exact non-cryptographic value binding for host evidence.
    public var attestationBinding: UserIntentAttestationBinding {
        UserIntentAttestationBinding(claim: self)
    }
}

/// A validated host-originated structured user-intent binding.
///
/// There is no public initializer. The value records an exact or bounded target,
/// intended capabilities/resources, identity, session, freshness, renewal, and
/// matching host evidence. It is an input to future policy, never authorization.
public struct UserIntentEnvelope: Sendable, Hashable {
    /// The exact validated intent identity.
    public let id: IntentID
    /// The exact understood intent version.
    public let version: IntentVersion
    /// The host-attested subject binding.
    public let subjectID: SubjectID
    /// The host-attested tenant binding.
    public let tenantID: TenantID
    /// The exact host-attested session state.
    public let sessionBinding: SecuritySessionBinding
    /// The complete validated structured scope.
    public let scope: IntentScope
    /// The explicit intent validity interval.
    public let validity: ValidityWindow
    /// The exact renewal generation.
    public let renewalGeneration: IntentRenewalGeneration
    /// The matching validated intent-capture evidence.
    public let attestation: ValidatedHostAttestation
    /// Optional non-authoritative display text.
    public let displaySummary: String?

    private init(claim: UserIntentClaim, attestation: ValidatedHostAttestation) {
        id = claim.id
        version = claim.version
        subjectID = claim.subjectID
        tenantID = claim.tenantID
        sessionBinding = claim.sessionBinding
        scope = claim.scope
        validity = claim.validity
        renewalGeneration = claim.renewalGeneration
        self.attestation = attestation
        displaySummary = claim.displaySummary
    }

    fileprivate static func validated(
        claim: UserIntentClaim,
        attestation: ValidatedHostAttestation
    ) -> UserIntentEnvelope {
        UserIntentEnvelope(claim: claim, attestation: attestation)
    }
}

/// Deterministic controlled construction of authenticated structured intent.
public enum UserIntentValidator: Sendable {
    /// Validates scope, registry maximums, target, freshness, and host evidence.
    ///
    /// This function performs no semantic text matching and produces no policy
    /// result. The exact lookup is used only to prevent intended capabilities or
    /// tool identity from exceeding the registered definition.
    public static func validate(
        _ claim: UserIntentClaim,
        lookup: ToolLookupResult,
        attestations: [ValidatedHostAttestation],
        evaluationTime: EpochSeconds
    ) throws -> UserIntentEnvelope {
        try Phase4Validation.validateLegacyIdentifier(claim.id.rawValue, field: .identifier)
        try validateScopeIdentifiers(
            subjectID: claim.subjectID,
            tenantID: claim.tenantID,
            sessionBinding: claim.sessionBinding
        )
        try Phase4Validation.validateDisplayText(claim.displaySummary)
        try Phase4Validation.validate(claim.validity, at: evaluationTime)
        try validateTarget(claim.scope.target, lookup: lookup)

        let maximum = lookup.definition.maximumCapabilities.map(\.id)
        guard claim.scope.capabilityScope.capabilities.allSatisfy(maximum.contains) else {
            throw Phase4Error.make(.capabilityScopeMismatch, field: .capabilities)
        }

        let scope = HostAttestationScope(
            subjectID: claim.subjectID,
            tenantID: claim.tenantID,
            sessionBinding: claim.sessionBinding
        )
        let attestation = try attestations.exactAttestation(
            id: claim.attestationID,
            fact: .userIntent(claim.attestationBinding),
            scope: scope,
            at: evaluationTime
        )
        guard attestation.role == .intentCaptureAuthority else {
            throw Phase4Error.make(.attestationRoleMismatch, field: .attestation)
        }
        return UserIntentEnvelope.validated(claim: claim, attestation: attestation)
    }

    private static func validateTarget(
        _ target: IntentTarget,
        lookup: ToolLookupResult
    ) throws {
        switch target {
        case .exactRequest(let request):
            guard requestMatchesLookup(request, lookup: lookup) else {
                throw Phase4Error.make(.requestMismatch, field: .intentScope)
            }
        case .boundedTool(let reference):
            guard reference == lookup.reference else {
                throw Phase4Error.make(.requestMismatch, field: .intentScope)
            }
        }
    }
}

func validateScopeIdentifiers(
    subjectID: SubjectID,
    tenantID: TenantID,
    sessionBinding: SecuritySessionBinding
) throws {
    try Phase4Validation.validateLegacyIdentifier(subjectID.rawValue, field: .subject)
    try Phase4Validation.validateLegacyIdentifier(tenantID.rawValue, field: .tenant)
    if case .session(let sessionID) = sessionBinding {
        try Phase4Validation.validateLegacyIdentifier(sessionID.rawValue, field: .session)
    }
}

func requestMatchesLookup(_ request: CanonicalRequest, lookup: ToolLookupResult) -> Bool {
    request.registrySnapshotID == lookup.reference.snapshotID
        && request.registrySnapshotVersion == lookup.reference.snapshotVersion
        && request.toolID == lookup.definition.toolID
        && request.toolVersion == lookup.definition.version
        && request.definitionID == lookup.definition.id
        && request.schemaID == lookup.definition.schemaReference.id
        && request.schemaVersion == lookup.definition.schemaReference.version
}
