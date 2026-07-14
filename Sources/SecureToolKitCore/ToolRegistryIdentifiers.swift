/// A host-supplied logical identity for a sequence of registry snapshots.
///
/// Construction validates lowercase ASCII syntax but does not authenticate the
/// publisher. Only an authorized host configuration path may publish snapshots.
public struct ToolRegistrySnapshotID: Sendable, Hashable {
    /// The exact validated snapshot identifier.
    public let rawValue: String

    /// Validates a lowercase ASCII alphanumeric/hyphen snapshot identifier.
    public init(validating rawValue: String) throws {
        try ToolRegistryValidation.validateOpaqueIdentifier(
            rawValue,
            invalidReason: .invalidSnapshotID,
            field: .snapshotID
        )
        self.rawValue = rawValue
    }
}

/// The explicit positive generation of one immutable registry snapshot.
///
/// Initial publication requires generation 1; successor publication requires
/// exactly the preceding generation plus one. The library never reads time or
/// randomness to generate versions.
public struct ToolRegistrySnapshotVersion: Sendable, Hashable, Comparable {
    /// The validated positive generation.
    public let generation: UInt64

    /// The canonical decimal representation.
    public var rawValue: String {
        String(generation)
    }

    /// Validates a canonical positive decimal snapshot version.
    public init(validating rawValue: String) throws {
        generation = try ToolRegistryValidation.validatePositiveGeneration(
            rawValue,
            invalidReason: .invalidSnapshotVersion,
            field: .snapshotVersion
        )
    }

    /// Validates a positive snapshot generation supplied explicitly by the host.
    public init(generation: UInt64) throws {
        guard generation > 0 else {
            throw ToolRegistryError.make(.invalidSnapshotVersion, field: .snapshotVersion)
        }
        self.generation = generation
    }

    /// Compares generations numerically for deterministic successor checks.
    public static func < (
        lhs: ToolRegistrySnapshotVersion,
        rhs: ToolRegistrySnapshotVersion
    ) -> Bool {
        lhs.generation < rhs.generation
    }
}

/// A non-URL identifier for host-owned documentation about a tool.
///
/// The value is descriptive metadata only. It contains no endpoint and cannot
/// grant authority, invoke a tool, or participate in policy decisions.
public struct DocumentationReferenceID: Sendable, Hashable {
    /// The exact validated lowercase ASCII reference value.
    public let rawValue: String

    /// Validates an exact bounded documentation reference identifier.
    public init(validating rawValue: String) throws {
        try ToolRegistryValidation.validateDocumentationReference(rawValue)
        self.rawValue = rawValue
    }
}
