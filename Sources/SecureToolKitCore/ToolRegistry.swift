private struct ToolIdentityKey: Sendable, Hashable {
    let toolID: ToolID
    let version: ToolVersion
}

/// A snapshot-bound reference to one exact tool definition.
///
/// A lookup result supplies references, though callers may also reconstruct one
/// from stored fields. A reference grants no authority. Exact lookup rejects it
/// if the snapshot or definition bindings do not match.
public struct ToolDefinitionReference: Sendable, Hashable {
    /// The logical registry snapshot identity.
    public let snapshotID: ToolRegistrySnapshotID

    /// The exact immutable snapshot generation.
    public let snapshotVersion: ToolRegistrySnapshotVersion

    /// The complete immutable registered definition value.
    ///
    /// Structural binding detects conflicting host reuse of snapshot ID/version
    /// without claiming a cryptographic or portable canonical commitment.
    public let definition: ToolDefinition

    /// Creates non-authoritative reference data with no validation or fallback.
    public init(
        snapshotID: ToolRegistrySnapshotID,
        snapshotVersion: ToolRegistrySnapshotVersion,
        definition: ToolDefinition
    ) {
        self.snapshotID = snapshotID
        self.snapshotVersion = snapshotVersion
        self.definition = definition
    }
}

/// A successful exact active or deprecated lookup.
///
/// Only `ToolRegistrySnapshot` constructs this value. It proves registry
/// resolution within one snapshot, not user intent, policy allowance,
/// capability grant, authorization, or permission to execute.
public struct ToolLookupResult: Sendable, Hashable {
    /// The exact immutable definition returned by the snapshot.
    public let definition: ToolDefinition

    /// The exact snapshot and definition binding for later phases.
    public let reference: ToolDefinitionReference

    fileprivate init(definition: ToolDefinition, reference: ToolDefinitionReference) {
        self.definition = definition
        self.reference = reference
    }
}

/// A mutable value-semantic staging area for host-configured definitions.
///
/// The draft is not a registry snapshot and grants no administrative authority.
/// A real integration may call publication only after authenticating an
/// authorized host configuration path. Model proposals have no publication API.
public struct ToolRegistryDraft: Sendable {
    private var definitions: [ToolDefinition]

    /// Creates an empty draft without a default snapshot or implicit authority.
    public init() {
        definitions = []
    }

    /// The current number of staged definitions.
    public var count: Int {
        definitions.count
    }

    /// Adds one already validated immutable definition to this value-semantic draft.
    ///
    /// Duplicate identity validation occurs across the complete set during
    /// publication. Exceeding the deterministic draft bound leaves the draft
    /// unchanged and fails closed.
    public mutating func add(_ definition: ToolDefinition) throws {
        guard definitions.count < ToolRegistryLimits.maximumDefinitionsPerSnapshot else {
            throw ToolRegistryError.make(
                .registryLimitExceeded,
                field: .definitions,
                limit: ToolRegistryLimits.maximumDefinitionsPerSnapshot
            )
        }
        definitions.append(definition)
    }

    /// Publishes generation 1 as one complete immutable snapshot.
    ///
    /// The host supplies identity/version explicitly. Publication reads no time,
    /// randomness, locale, environment, network, filesystem, or global state.
    /// Any validation failure returns no snapshot.
    public func publishInitial(
        snapshotID: ToolRegistrySnapshotID,
        version: ToolRegistrySnapshotVersion
    ) throws -> ToolRegistrySnapshot {
        guard version.generation == 1 else {
            throw ToolRegistryError.make(
                .invalidSnapshotVersion,
                field: .snapshotVersion
            )
        }
        return try ToolRegistrySnapshot.publish(
            snapshotID: snapshotID,
            version: version,
            definitions: definitions,
            previous: nil
        )
    }

    /// Publishes the exact next generation without mutating the preceding snapshot.
    ///
    /// The successor must retain every earlier definition, preserve immutable
    /// registration content, and use only one-way lifecycle transitions. Failure
    /// is all-or-nothing and returns no partial snapshot.
    public func publishSuccessor(
        snapshotID: ToolRegistrySnapshotID,
        version: ToolRegistrySnapshotVersion,
        replacing previous: ToolRegistrySnapshot
    ) throws -> ToolRegistrySnapshot {
        guard snapshotID == previous.id else {
            throw ToolRegistryError.make(.staleSnapshot, field: .snapshotID)
        }
        guard
            previous.version.generation < UInt64.max,
            version.generation == previous.version.generation + 1
        else {
            throw ToolRegistryError.make(.staleSnapshot, field: .snapshotVersion)
        }
        return try ToolRegistrySnapshot.publish(
            snapshotID: snapshotID,
            version: version,
            definitions: definitions,
            previous: previous
        )
    }
}

/// An immutable, deterministic, concurrency-safe registry snapshot.
///
/// A snapshot contains data only. It is safe to retain across later publication
/// because publication constructs a new value and cannot mutate this one. Exact
/// registry lookup grants no capability, policy allowance, or execution authority.
public struct ToolRegistrySnapshot: Sendable, Hashable {
    /// The host-supplied logical snapshot identity.
    public let id: ToolRegistrySnapshotID

    /// The exact immutable snapshot generation.
    public let version: ToolRegistrySnapshotVersion

    private let orderedDefinitions: [ToolDefinition]

    /// Definitions in deterministic tool-ID, numeric-version, definition-ID order.
    public var definitions: [ToolDefinition] {
        orderedDefinitions
    }

    /// The number of definitions, including deprecated and retired history.
    public var count: Int {
        orderedDefinitions.count
    }

    private init(
        id: ToolRegistrySnapshotID,
        version: ToolRegistrySnapshotVersion,
        orderedDefinitions: [ToolDefinition]
    ) {
        self.id = id
        self.version = version
        self.orderedDefinitions = orderedDefinitions
    }

    /// Resolves one exact active or deprecated tool definition and version.
    ///
    /// The method never chooses a latest version, falls back, normalizes, or
    /// returns retired content. Typed privacy-safe errors distinguish unknown
    /// tool, unknown version, retirement, and impossible ambiguity.
    public func lookup(toolID: ToolID, version: ToolVersion) throws -> ToolLookupResult {
        var sawTool = false
        var match: ToolDefinition?

        for definition in orderedDefinitions where definition.toolID == toolID {
            sawTool = true
            guard definition.version == version else {
                continue
            }
            guard match == nil else {
                throw ToolRegistryError.make(.ambiguousDefinition, field: .publication)
            }
            match = definition
        }

        guard sawTool else {
            throw ToolRegistryError.make(.unknownTool, field: .toolID)
        }
        guard let definition = match else {
            throw ToolRegistryError.make(.unknownToolVersion, field: .toolVersion)
        }
        guard definition.lifecycle != .retired else {
            throw ToolRegistryError.make(.retiredDefinition, field: .lifecycle)
        }

        let reference = ToolDefinitionReference(
            snapshotID: id,
            snapshotVersion: self.version,
            definition: definition
        )
        return ToolLookupResult(definition: definition, reference: reference)
    }

    /// Resolves a complete snapshot-bound reference without fallback.
    ///
    /// Snapshot mismatch fails as stale before exact definition lookup. A matching
    /// tool/version with another definition identifier fails as a reference mismatch.
    public func lookup(reference: ToolDefinitionReference) throws -> ToolLookupResult {
        guard reference.snapshotID == id, reference.snapshotVersion == version else {
            throw ToolRegistryError.make(.staleSnapshot, field: .definitionReference)
        }
        let result = try lookup(
            toolID: reference.definition.toolID,
            version: reference.definition.version
        )
        guard result.definition == reference.definition else {
            throw ToolRegistryError.make(
                .definitionReferenceMismatch,
                field: .definitionReference
            )
        }
        return result
    }

    /// Inspects one exact definition identifier, including retired history.
    ///
    /// Historical inspection is deliberately separate from ordinary lookup and
    /// grants no authority or eligibility. Unknown identifiers fail closed.
    public func inspectDefinition(id: ToolDefinitionID) throws -> ToolDefinition {
        guard let definition = orderedDefinitions.first(where: { $0.id == id }) else {
            throw ToolRegistryError.make(.unknownDefinition, field: .definitionID)
        }
        return definition
    }

    fileprivate static func publish(
        snapshotID: ToolRegistrySnapshotID,
        version: ToolRegistrySnapshotVersion,
        definitions: [ToolDefinition],
        previous: ToolRegistrySnapshot?
    ) throws -> ToolRegistrySnapshot {
        guard definitions.count <= ToolRegistryLimits.maximumDefinitionsPerSnapshot else {
            throw ToolRegistryError.make(
                .registryLimitExceeded,
                field: .definitions,
                limit: ToolRegistryLimits.maximumDefinitionsPerSnapshot
            )
        }

        var identities = Set<ToolIdentityKey>()
        var definitionIDs = Set<ToolDefinitionID>()
        for definition in definitions {
            let identity = ToolIdentityKey(toolID: definition.toolID, version: definition.version)
            guard identities.insert(identity).inserted else {
                throw ToolRegistryError.make(.duplicateToolIdentity, field: .publication)
            }
            guard definitionIDs.insert(definition.id).inserted else {
                throw ToolRegistryError.make(.duplicateDefinitionID, field: .publication)
            }
        }

        if let previous {
            try validateSuccessor(definitions, replacing: previous)
        } else {
            guard definitions.allSatisfy({ $0.lifecycle == .active }) else {
                throw ToolRegistryError.make(
                    .invalidLifecycleTransition,
                    field: .lifecycle
                )
            }
        }

        let ordered = definitions.sorted(by: deterministicOrder)
        return ToolRegistrySnapshot(
            id: snapshotID,
            version: version,
            orderedDefinitions: ordered
        )
    }

    private static func validateSuccessor(
        _ definitions: [ToolDefinition],
        replacing previous: ToolRegistrySnapshot
    ) throws {
        for prior in previous.orderedDefinitions {
            guard
                let successor = definitions.first(where: {
                    $0.toolID == prior.toolID && $0.version == prior.version
                })
            else {
                throw ToolRegistryError.make(
                    .invalidLifecycleTransition,
                    field: .lifecycle
                )
            }
            guard successor.hasSameRegistrationContent(as: prior) else {
                throw ToolRegistryError.make(
                    .definitionReferenceMismatch,
                    field: .definitionReference
                )
            }
            guard prior.lifecycle.permitsTransition(to: successor.lifecycle) else {
                throw ToolRegistryError.make(
                    .invalidLifecycleTransition,
                    field: .lifecycle
                )
            }
        }

        for definition in definitions {
            let existed = previous.orderedDefinitions.contains {
                $0.toolID == definition.toolID && $0.version == definition.version
            }
            if !existed, definition.lifecycle != .active {
                throw ToolRegistryError.make(
                    .invalidLifecycleTransition,
                    field: .lifecycle
                )
            }
        }
    }

    private static func deterministicOrder(
        _ lhs: ToolDefinition,
        _ rhs: ToolDefinition
    ) -> Bool {
        if lhs.toolID.rawValue != rhs.toolID.rawValue {
            return lhs.toolID.rawValue < rhs.toolID.rawValue
        }
        if lhs.version != rhs.version {
            return lhs.version < rhs.version
        }
        return lhs.id.rawValue < rhs.id.rawValue
    }
}
