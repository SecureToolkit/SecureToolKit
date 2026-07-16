/// A least-authority role that a host integration may assign to an attester.
///
/// Roles authorize only validation of their matching fact category inside the
/// host-controlled Phase 4 path. They are not capabilities or policy grants.
public enum HostAttestationRole: Sendable, Hashable {
    /// Supplies authentication and security-context classifications.
    case authenticationAuthority
    /// Supplies explicit structured user-intent capture facts.
    case intentCaptureAuthority
    /// Reviews provenance identity, custody, and transformation facts.
    case provenanceAuthority
    /// Reports influences visible within one named collection boundary.
    case influenceCollector
    /// Supplies an exact delegation reference for a security context.
    case delegationAuthority
    /// Publishes deterministic policy snapshots within one host domain.
    case policyAdministrationAuthority

    var deterministicOrder: UInt8 {
        switch self {
        case .authenticationAuthority: 0
        case .intentCaptureAuthority: 1
        case .provenanceAuthority: 2
        case .influenceCollector: 3
        case .delegationAuthority: 4
        case .policyAdministrationAuthority: 5
        }
    }
}

/// Untrusted configuration data describing one host attestation authority.
///
/// A host administrator supplies this claim through an authenticated
/// integration path. Model output must never be routed to authority validation.
public struct HostAuthorityClaim: Sendable, Hashable {
    /// The claimed exact authority identity.
    public let id: HostAuthorityID
    /// The claimed least-authority roles.
    public let roles: [HostAttestationRole]
    /// The exact capability and resource ceilings asserted by host bootstrap.
    public let scope: HostAuthorityScope

    /// Creates configuration data without publishing trusted authority.
    public init(
        id: HostAuthorityID,
        roles: [HostAttestationRole],
        scope: HostAuthorityScope
    ) {
        self.id = id
        self.roles = roles
        self.scope = scope
    }
}

/// A validated host-controlled authority descriptor.
///
/// This value has no public initializer. Validation is structural rather than
/// cryptographic; the host must restrict the validator to authenticated
/// configuration code. It does not grant tool capability or execution authority.
public struct HostAuthority: Sendable, Hashable {
    /// The exact configured authority identity.
    public let id: HostAuthorityID
    /// Unique roles in deterministic order.
    public let roles: [HostAttestationRole]
    /// Exact immutable authority ceilings.
    public let scope: HostAuthorityScope
    private let capabilityBoundary: HostCapabilityBoundary

    fileprivate init(
        id: HostAuthorityID,
        roles: [HostAttestationRole],
        scope: HostAuthorityScope,
        capabilityBoundary: HostCapabilityBoundary
    ) {
        self.id = id
        self.roles = roles
        self.scope = scope
        self.capabilityBoundary = capabilityBoundary
    }

    func isBound(to capabilityBoundary: HostCapabilityBoundary) -> Bool {
        self.capabilityBoundary === capabilityBoundary
    }

    /// Exact equality includes the private retained host-domain identity.
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id && lhs.roles == rhs.roles && lhs.scope == rhs.scope
            && lhs.capabilityBoundary === rhs.capabilityBoundary
    }

    /// Hashing exposes no address-like boundary token.
    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
        hasher.combine(roles)
        hasher.combine(scope)
    }
}

/// Deterministic publication of a host authority from host-controlled configuration.
public enum HostAuthorityValidator: Sendable {
    /// Validates one nonempty, unique, bounded authority role declaration.
    ///
    /// Calling this method is authority-sensitive host orchestration. The method
    /// performs no identity-provider lookup, signature verification, or policy.
    public static func validate(
        _ claim: HostAuthorityClaim,
        capabilityBoundary: HostCapabilityBoundary
    ) throws -> HostAuthority {
        guard !claim.roles.isEmpty else {
            throw Phase4Error.make(.invalidHostAuthority, field: .hostAuthority)
        }
        guard claim.roles.count <= Phase4Limits.maximumAttestations else {
            throw Phase4Error.make(
                .resourceLimitExceeded,
                field: .hostAuthority,
                limit: Phase4Limits.maximumAttestations
            )
        }
        var unique: [HostAttestationRole] = []
        for role in claim.roles {
            guard !unique.contains(role) else {
                throw Phase4Error.make(.invalidHostAuthority, field: .hostAuthority)
            }
            unique.append(role)
        }
        return HostAuthority(
            id: claim.id,
            roles: unique.sorted { $0.deterministicOrder < $1.deterministicOrder },
            scope: claim.scope,
            capabilityBoundary: capabilityBoundary
        )
    }
}

/// The exact subject, tenant, and session scope of one attested fact.
///
/// This is raw evidence data. It becomes a validated binding only inside a
/// `ValidatedHostAttestation` constructed with a matching authority role.
public struct HostAttestationScope: Sendable, Hashable {
    /// The exact claimed subject.
    public let subjectID: SubjectID
    /// The exact claimed tenant boundary.
    public let tenantID: TenantID
    /// The exact session or explicit session-independent state.
    public let sessionBinding: SecuritySessionBinding

    /// Creates unvalidated attestation scope data.
    public init(
        subjectID: SubjectID,
        tenantID: TenantID,
        sessionBinding: SecuritySessionBinding
    ) {
        self.subjectID = subjectID
        self.tenantID = tenantID
        self.sessionBinding = sessionBinding
    }
}

/// A closed fact category and exact structural fact in a host attestation.
public enum HostAttestationFact: Sendable, Hashable {
    /// Attests one exact security-context claim value.
    case securityContext(SecurityContextAttestationBinding)
    /// Attests one exact structured intent capture value.
    case userIntent(UserIntentAttestationBinding)
    /// Attests one exact provenance record value.
    case provenance(ProvenanceAttestationBinding)
    /// Attests one boundary and exact included influence-ID collection.
    case influenceCollection(InfluenceCollectionAttestationBinding)
    /// Attests one exact delegation reference.
    case delegation(DelegationID)

    var requiredRole: HostAttestationRole {
        switch self {
        case .securityContext: .authenticationAuthority
        case .userIntent: .intentCaptureAuthority
        case .provenance: .provenanceAuthority
        case .influenceCollection: .influenceCollector
        case .delegation: .delegationAuthority
        }
    }
}

/// A raw, bounded, non-cryptographic host attestation claim.
///
/// Any caller can hold this data, so the claim alone is untrusted. A
/// host-controlled validator must match its issuer, role, fact, scope, and
/// freshness. The optional revocation reference is a placeholder only; Phase 4
/// implements no revocation service or trust store.
public struct HostAttestationClaim: Sendable, Hashable {
    /// The claimed unique attestation identity.
    public let id: HostAttestationID
    /// The claimed issuer identity.
    public let issuerID: HostAuthorityID
    /// The single intended least-authority role.
    public let role: HostAttestationRole
    /// The exact subject, tenant, and session claim.
    public let scope: HostAttestationScope
    /// The explicit claimed validity interval.
    public let validity: ValidityWindow
    /// The exact claimed fact category and identity.
    public let fact: HostAttestationFact
    /// A privacy-safe host revocation reference, if one is tracked externally.
    public let revocationReferenceID: EvidenceReferenceID?

    /// Creates raw evidence without validating or authenticating it.
    public init(
        id: HostAttestationID,
        issuerID: HostAuthorityID,
        role: HostAttestationRole,
        scope: HostAttestationScope,
        validity: ValidityWindow,
        fact: HostAttestationFact,
        revocationReferenceID: EvidenceReferenceID? = nil
    ) {
        self.id = id
        self.issuerID = issuerID
        self.role = role
        self.scope = scope
        self.validity = validity
        self.fact = fact
        self.revocationReferenceID = revocationReferenceID
    }
}

/// Structurally validated host evidence for one exact fact and role.
///
/// This value has no public initializer. It proves only that explicit data was
/// accepted through a selected host authority descriptor; Phase 4 makes no
/// cryptographic or remote-authentication claim and grants no tool authority.
public struct ValidatedHostAttestation: Sendable, Hashable {
    /// The exact attestation identity.
    public let id: HostAttestationID
    /// The selected configured issuer.
    public let issuerID: HostAuthorityID
    /// The exact host authority, including its opaque capability boundary.
    public let hostAuthority: HostAuthority
    /// The validated least-authority role.
    public let role: HostAttestationRole
    /// The validated exact scope.
    public let scope: HostAttestationScope
    /// The explicit validity interval.
    public let validity: ValidityWindow
    /// The exact validated fact binding.
    public let fact: HostAttestationFact
    /// The optional external revocation reference placeholder.
    public let revocationReferenceID: EvidenceReferenceID?

    fileprivate init(claim: HostAttestationClaim, authority: HostAuthority) {
        id = claim.id
        issuerID = claim.issuerID
        hostAuthority = authority
        role = claim.role
        scope = claim.scope
        validity = claim.validity
        fact = claim.fact
        revocationReferenceID = claim.revocationReferenceID
    }
}

/// Pure structural validation for raw host attestation claims.
public enum HostAttestationValidator: Sendable {
    /// Validates one bounded attestation against one selected host authority.
    ///
    /// Evaluation time is explicit. Wrong issuer, unconfigured role, fact-role
    /// mismatch, unsafe scope identity, and stale evidence all fail closed.
    public static func validate(
        _ claim: HostAttestationClaim,
        authority: HostAuthority,
        capabilityBoundary: HostCapabilityBoundary,
        evaluationTime: EpochSeconds
    ) throws -> ValidatedHostAttestation {
        guard authority.isBound(to: capabilityBoundary) else {
            throw Phase4Error.make(.invalidHostAuthority, field: .hostAuthority)
        }
        guard claim.issuerID == authority.id else {
            throw Phase4Error.make(.attestationIssuerMismatch, field: .attestation)
        }
        guard authority.roles.contains(claim.role), claim.role == claim.fact.requiredRole else {
            throw Phase4Error.make(.attestationRoleMismatch, field: .attestation)
        }
        try validateScope(claim.scope)
        try Phase4Validation.validate(claim.validity, at: evaluationTime)
        return ValidatedHostAttestation(claim: claim, authority: authority)
    }

    /// Validates a bounded, duplicate-free collection in deterministic ID order.
    public static func validate(
        _ claims: [HostAttestationClaim],
        authority: HostAuthority,
        capabilityBoundary: HostCapabilityBoundary,
        evaluationTime: EpochSeconds
    ) throws -> [ValidatedHostAttestation] {
        guard claims.count <= Phase4Limits.maximumAttestations else {
            throw Phase4Error.make(
                .resourceLimitExceeded,
                field: .attestation,
                limit: Phase4Limits.maximumAttestations
            )
        }
        var result: [ValidatedHostAttestation] = []
        for claim in claims {
            guard !result.contains(where: { $0.id == claim.id }) else {
                throw Phase4Error.make(.invalidAttestation, field: .attestation)
            }
            result.append(
                try validate(
                    claim,
                    authority: authority,
                    capabilityBoundary: capabilityBoundary,
                    evaluationTime: evaluationTime
                )
            )
        }
        return result.sorted { $0.id < $1.id }
    }

    /// Validates claims using distinct least-authority issuers in one host domain.
    ///
    /// Authority IDs and configured roles must be unambiguous. All issuer scopes
    /// must equal the authenticated entitlement ceiling; composition never unions
    /// or broadens capability or resource authority.
    public static func validate(
        _ claims: [HostAttestationClaim],
        authorities: [HostAuthority],
        capabilityBoundary: HostCapabilityBoundary,
        evaluationTime: EpochSeconds
    ) throws -> [ValidatedHostAttestation] {
        guard !authorities.isEmpty,
            authorities.count <= Phase4Limits.maximumAttestations
        else {
            throw Phase4Error.make(.invalidHostAuthority, field: .hostAuthority)
        }
        guard authorities.allSatisfy({ $0.isBound(to: capabilityBoundary) }) else {
            throw Phase4Error.make(.invalidHostAuthority, field: .hostAuthority)
        }
        let ordered = authorities.sorted { $0.id < $1.id }
        guard Set(ordered.map(\.id)).count == ordered.count else {
            throw Phase4Error.make(.invalidHostAuthority, field: .hostAuthority)
        }
        guard let entitlementScope = ordered.first?.scope,
            ordered.allSatisfy({ $0.scope == entitlementScope })
        else {
            throw Phase4Error.make(.authorityScopeMismatch, field: .hostAuthority)
        }
        var roleIssuers: [HostAttestationRole: HostAuthorityID] = [:]
        for authority in ordered {
            for role in authority.roles {
                guard roleIssuers[role] == nil else {
                    throw Phase4Error.make(.duplicateRoleAuthority, field: .hostAuthority)
                }
                roleIssuers[role] = authority.id
            }
        }
        guard claims.count <= Phase4Limits.maximumAttestations else {
            throw Phase4Error.make(
                .resourceLimitExceeded,
                field: .attestation,
                limit: Phase4Limits.maximumAttestations
            )
        }
        var result: [ValidatedHostAttestation] = []
        for claim in claims {
            guard !result.contains(where: { $0.id == claim.id }) else {
                throw Phase4Error.make(.invalidAttestation, field: .attestation)
            }
            guard
                let authority = ordered.first(where: {
                    $0.id == claim.issuerID && $0.roles.contains(claim.role)
                })
            else {
                throw Phase4Error.make(.attestationIssuerMismatch, field: .attestation)
            }
            result.append(
                try validate(
                    claim,
                    authority: authority,
                    capabilityBoundary: capabilityBoundary,
                    evaluationTime: evaluationTime
                )
            )
        }
        return result.sorted { $0.id < $1.id }
    }

    private static func validateScope(_ scope: HostAttestationScope) throws {
        try Phase4Validation.validateLegacyIdentifier(scope.subjectID.rawValue, field: .subject)
        try Phase4Validation.validateLegacyIdentifier(scope.tenantID.rawValue, field: .tenant)
        if case .session(let sessionID) = scope.sessionBinding {
            try Phase4Validation.validateLegacyIdentifier(sessionID.rawValue, field: .session)
        }
    }
}

extension Array where Element == ValidatedHostAttestation {
    func exactAttestation(
        id: HostAttestationID,
        fact: HostAttestationFact,
        scope: HostAttestationScope,
        at evaluationTime: EpochSeconds
    ) throws -> ValidatedHostAttestation {
        guard let attestation = first(where: { $0.id == id }) else {
            throw Phase4Error.make(.invalidAttestation, field: .attestation)
        }
        guard attestation.fact == fact else {
            throw Phase4Error.make(.attestationFactMismatch, field: .attestation)
        }
        guard attestation.scope == scope else {
            throw Phase4Error.make(.attestationScopeMismatch, field: .attestation)
        }
        try Phase4Validation.validate(attestation.validity, at: evaluationTime)
        return attestation
    }
}
