private struct PolicyKey: Sendable, Hashable {
    let id: PolicyID
    let version: PolicyVersion
}

/// Value-semantic administrative staging. It is not a published policy source.
public struct PolicyDraft: Sendable {
    private var definitions: [PolicyDefinition] = []

    /// Creates empty staging without a default or published policy.
    public init() {}

    /// Number of currently staged definitions.
    public var count: Int { definitions.count }

    /// Adds one validated definition or fails without changing the draft.
    public mutating func add(_ definition: PolicyDefinition) throws {
        guard definitions.count < PolicyLimits.maximumPoliciesPerSnapshot else {
            throw PolicyPublicationError.make(
                .excessivePolicies,
                limit: PolicyLimits.maximumPoliciesPerSnapshot
            )
        }
        definitions.append(definition)
    }

    /// Publishes an immutable generation-one snapshot all-or-nothing.
    public func publishInitial(
        id: PolicySnapshotID,
        authority: HostAuthority,
        capabilityBoundary: HostCapabilityBoundary
    ) throws -> PolicySnapshot {
        try PolicyPublisher.publish(
            id: id,
            version: PolicySnapshotVersion(1),
            definitions: definitions,
            previous: nil,
            authority: authority,
            capabilityBoundary: capabilityBoundary
        )
    }

    /// Publishes the exact next generation while preserving lifecycle history.
    public func publishSuccessor(
        id: PolicySnapshotID,
        version: PolicySnapshotVersion,
        previous: PolicySnapshot,
        authority: HostAuthority,
        capabilityBoundary: HostCapabilityBoundary
    ) throws -> PolicySnapshot {
        try PolicyPublisher.publish(
            id: id,
            version: version,
            definitions: definitions,
            previous: previous,
            authority: authority,
            capabilityBoundary: capabilityBoundary
        )
    }
}

/// One immutable, deterministic policy publication.
///
/// There is no public initializer. Exact lookup has no "latest" fallback and
/// rejects retired entries. A snapshot and every decision remain non-authoritative.
public struct PolicySnapshot: Sendable, Hashable {
    /// Exact snapshot lineage identity.
    public let id: PolicySnapshotID
    /// Exact immutable snapshot generation.
    public let version: PolicySnapshotVersion
    /// Validated policies in deterministic identity/version order.
    public let policies: [PolicyDefinition]
    /// Exact least-authority policy administrator that published this snapshot.
    public let publisherAuthority: HostAuthority
    private let capabilityBoundary: HostCapabilityBoundary

    /// Resolves only one exact active or deprecated policy version.
    public func lookup(id: PolicyID, version: PolicyVersion) throws -> PolicyDefinition {
        guard let policy = policy(id: id, version: version) else {
            throw PolicyLookupError(reason: .unknownPolicy, policyID: id, policyVersion: version)
        }
        guard policy.lifecycle != .retired else {
            throw PolicyLookupError(reason: .retiredPolicy, policyID: id, policyVersion: version)
        }
        return policy
    }

    /// Inspects retained history, including retired policy versions.
    public func inspect(id: PolicyID, version: PolicyVersion) -> PolicyDefinition? {
        policy(id: id, version: version)
    }

    func policy(id: PolicyID, version: PolicyVersion) -> PolicyDefinition? {
        policies.first { $0.id == id && $0.version == version }
    }

    func isBound(to capabilityBoundary: HostCapabilityBoundary) -> Bool {
        self.capabilityBoundary === capabilityBoundary
    }

    /// Exact equality includes immutable content and private domain identity.
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id && lhs.version == rhs.version && lhs.policies == rhs.policies
            && lhs.publisherAuthority == rhs.publisherAuthority
            && lhs.capabilityBoundary === rhs.capabilityBoundary
    }

    /// Hashing exposes no address-like boundary token.
    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
        hasher.combine(version)
        hasher.combine(policies)
        hasher.combine(publisherAuthority)
    }

    fileprivate static func published(
        id: PolicySnapshotID,
        version: PolicySnapshotVersion,
        policies: [PolicyDefinition],
        publisherAuthority: HostAuthority,
        capabilityBoundary: HostCapabilityBoundary
    ) -> Self {
        Self(
            id: id,
            version: version,
            policies: policies,
            publisherAuthority: publisherAuthority,
            capabilityBoundary: capabilityBoundary
        )
    }
}

/// Stable exact-lookup rejection categories.
public enum PolicyLookupFailure: Sendable, Hashable {
    case unknownPolicy
    case retiredPolicy
}

/// Safe exact-lookup failure containing only typed administrative identities.
public struct PolicyLookupError: Sendable, Hashable, Error {
    /// Stable lookup failure category.
    public let reason: PolicyLookupFailure
    /// Safe exact requested policy identity.
    public let policyID: PolicyID
    /// Safe exact requested policy generation.
    public let policyVersion: PolicyVersion
}

enum PolicyPublisher {
    static func publish(
        id: PolicySnapshotID,
        version: PolicySnapshotVersion,
        definitions: [PolicyDefinition],
        previous: PolicySnapshot?,
        authority: HostAuthority,
        capabilityBoundary: HostCapabilityBoundary
    ) throws -> PolicySnapshot {
        guard !definitions.isEmpty else { throw PolicyPublicationError.make(.emptyRuleSet) }
        guard definitions.count <= PolicyLimits.maximumPoliciesPerSnapshot else {
            throw PolicyPublicationError.make(.excessivePolicies)
        }
        guard authority.isBound(to: capabilityBoundary),
            authority.roles.contains(.policyAdministrationAuthority)
        else {
            throw PolicyPublicationError.make(.policyPublicationRejected)
        }
        let ruleCount = definitions.reduce(0) { $0 + $1.rules.count }
        guard ruleCount <= PolicyLimits.maximumRulesPerSnapshot else {
            throw PolicyPublicationError.make(
                .excessiveRules,
                limit: PolicyLimits.maximumRulesPerSnapshot
            )
        }
        let nodeCount = definitions.reduce(0) { total, definition in
            total + definition.rules.reduce(0) { $0 + $1.condition.aggregateNodeCount }
        }
        guard nodeCount <= PolicyLimits.maximumConditionNodesPerSnapshot else {
            throw PolicyPublicationError.make(
                .excessiveConditions,
                limit: PolicyLimits.maximumConditionNodesPerSnapshot
            )
        }
        let keys = definitions.map { PolicyKey(id: $0.id, version: $0.version) }
        guard Set(keys).count == keys.count else {
            throw PolicyPublicationError.make(.duplicatePolicy)
        }
        if let previous {
            guard previous.isBound(to: capabilityBoundary) else {
                throw PolicyPublicationError.make(.policyPublicationRejected)
            }
            guard previous.id == id,
                previous.version.generation < UInt64.max,
                version.generation == previous.version.generation + 1
            else { throw PolicyPublicationError.make(.snapshotVersionMismatch) }
            try validateSuccessor(definitions, previous: previous)
        } else if version.generation != 1 {
            throw PolicyPublicationError.make(.snapshotVersionMismatch)
        }
        return PolicySnapshot.published(
            id: id,
            version: version,
            policies: definitions.sorted {
                ($0.id.rawValue, $0.version.generation)
                    < ($1.id.rawValue, $1.version.generation)
            },
            publisherAuthority: authority,
            capabilityBoundary: capabilityBoundary
        )
    }

    private static func validateSuccessor(
        _ definitions: [PolicyDefinition],
        previous: PolicySnapshot
    ) throws {
        for old in previous.policies {
            guard
                let next = definitions.first(where: { $0.id == old.id && $0.version == old.version }
                )
            else { throw PolicyPublicationError.make(.policyPublicationRejected) }
            guard old.rules == next.rules,
                permitsTransition(from: old.lifecycle, to: next.lifecycle)
            else { throw PolicyPublicationError.make(.policyPublicationRejected) }
        }
    }

    private static func permitsTransition(
        from old: PolicyLifecycleState,
        to new: PolicyLifecycleState
    ) -> Bool {
        switch (old, new) {
        case (.active, .active), (.active, .deprecated), (.active, .retired),
            (.deprecated, .deprecated), (.deprecated, .retired), (.retired, .retired):
            true
        default: false
        }
    }
}
