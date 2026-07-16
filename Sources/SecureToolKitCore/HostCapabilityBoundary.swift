/// An opaque in-process capability establishing one host trust boundary.
///
/// Equality is object identity. Creating another instance, even with identical
/// host claims, cannot satisfy a binding to this instance. The host must create
/// one boundary in authenticated bootstrap code and withhold it from untrusted
/// plugins. This is capability discipline, not cryptography or process isolation.
public final class HostCapabilityBoundary: Sendable {
    /// Establishes a new independent host capability boundary.
    ///
    /// Construction does not authenticate a user. Possession controls access to
    /// authority validation, authorization issuance, and artifact validation.
    public init() {}
}

/// Exact immutable ceilings established by authenticated host bootstrap.
///
/// These values are authority upper bounds, not policy output or execution
/// permission. Capabilities are nonempty. Resources may be exactly empty for a
/// genuinely resource-free tool; empty is never a wildcard.
public struct HostAuthorityScope: Sendable, Hashable {
    /// Maximum capabilities the authenticated host may authorize.
    public let capabilities: [CapabilityID]
    /// Exact resources the authenticated host may authorize.
    public let resources: [ResourceID]

    /// Validates explicit fail-closed host authority ceilings.
    public init(capabilities: [CapabilityID], resources: [ResourceID]) throws {
        guard !capabilities.isEmpty, Set(capabilities).count == capabilities.count else {
            throw Phase4Error.make(.invalidHostAuthority, field: .capabilities)
        }
        guard capabilities.count <= Phase4Limits.maximumIntentCapabilities else {
            throw Phase4Error.make(
                .resourceLimitExceeded,
                field: .capabilities,
                limit: Phase4Limits.maximumIntentCapabilities
            )
        }
        guard Set(resources).count == resources.count else {
            throw Phase4Error.make(.invalidHostAuthority, field: .resources)
        }
        guard resources.count <= Phase4Limits.maximumIntentResources else {
            throw Phase4Error.make(
                .resourceLimitExceeded,
                field: .resources,
                limit: Phase4Limits.maximumIntentResources
            )
        }
        for resource in resources {
            try Phase4Validation.validateLegacyIdentifier(resource.rawValue, field: .resources)
        }
        self.capabilities = capabilities.sorted { $0.rawValue < $1.rawValue }
        self.resources = resources.sorted { $0.rawValue < $1.rawValue }
    }
}
