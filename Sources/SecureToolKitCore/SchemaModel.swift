/// The exact identity of one host-governed schema family.
public struct SchemaID: Sendable, Hashable {
    /// The validated lowercase ASCII identifier.
    public let rawValue: String

    /// Validates a 1...64 byte lowercase ASCII alphanumeric/hyphen identifier.
    public init(validating rawValue: String) throws {
        try SchemaModelValidation.validateRestrictedName(
            rawValue,
            reason: .invalidSchemaID,
            maximumLength: SchemaLimits.maximumSchemaIDLength
        )
        self.rawValue = rawValue
    }
}

/// A closed, independently versioned Phase 3 schema format.
public enum SchemaVersion: Sendable, Hashable {
    /// The only schema-model version understood in Phase 3.
    case v1

    /// The canonical positive generation of this schema-model version.
    public var generation: UInt16 { 1 }

    /// Rejects every generation not explicitly understood by this library.
    public init(validating generation: UInt16) throws {
        guard generation == 1 else {
            throw SchemaValidationError.make(.unsupportedSchemaVersion)
        }
        self = .v1
    }
}

/// The canonical security representation version, separate from schema version.
public enum CanonicalizationVersion: Sendable, Hashable {
    /// The tagged, length-delimited Phase 3 canonical representation.
    case v1

    /// The canonical positive generation of this representation.
    public var generation: UInt16 { 1 }

    /// Rejects every representation generation not explicitly understood.
    public init(validating generation: UInt16) throws {
        guard generation == 1 else {
            throw SchemaValidationError.make(.unsupportedCanonicalizationVersion)
        }
        self = .v1
    }
}

/// An exact, versioned schema reference stored by a tool definition.
public struct SchemaReference: Sendable, Hashable {
    /// The schema family identity.
    public let id: SchemaID

    /// The exact schema-model version.
    public let version: SchemaVersion

    /// Creates an exact non-authoritative schema binding.
    public init(id: SchemaID, version: SchemaVersion) {
        self.id = id
        self.version = version
    }
}

/// A restricted exact field name used by closed object schemas.
public struct FieldName: Sendable, Hashable, Comparable {
    /// The validated lowercase ASCII field name.
    public let rawValue: String

    /// Validates exact lowercase ASCII alphanumeric/hyphen syntax.
    public init(validating rawValue: String) throws {
        try SchemaModelValidation.validateRestrictedName(
            rawValue,
            reason: .invalidFieldName,
            maximumLength: SchemaLimits.maximumNameLength
        )
        self.rawValue = rawValue
    }

    /// Orders names by their exact ASCII bytes for canonical object ordering.
    public static func < (lhs: FieldName, rhs: FieldName) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// One exact member name in a closed enum schema.
public struct EnumCaseName: Sendable, Hashable, Comparable {
    /// The validated lowercase ASCII enum case.
    public let rawValue: String

    /// Validates exact lowercase ASCII alphanumeric/hyphen syntax.
    public init(validating rawValue: String) throws {
        try SchemaModelValidation.validateRestrictedName(
            rawValue,
            reason: .invalidEnumCase,
            maximumLength: SchemaLimits.maximumNameLength
        )
        self.rawValue = rawValue
    }

    /// Orders cases by their exact ASCII bytes.
    public static func < (lhs: EnumCaseName, rhs: EnumCaseName) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// Whether one closed object field must be present.
public enum FieldRequirement: Sendable, Hashable {
    /// Absence fails closed.
    case required

    /// Absence is allowed and produces no default or canonical field.
    case optional
}

/// A closed exact enum schema with no aliases or case folding.
public struct EnumSchema: Sendable, Hashable {
    /// Cases in exact deterministic byte order.
    public let cases: [EnumCaseName]

    /// Validates a nonempty, unique, bounded set of exact enum cases.
    public init(cases: [EnumCaseName]) throws {
        guard !cases.isEmpty else {
            throw SchemaValidationError.make(.emptyEnum)
        }
        guard cases.count <= SchemaLimits.maximumEnumCases else {
            throw SchemaValidationError.make(
                .schemaLimitExceeded,
                limit: SchemaLimits.maximumEnumCases
            )
        }
        var seen = Set<EnumCaseName>()
        for enumCase in cases where !seen.insert(enumCase).inserted {
            throw SchemaValidationError.make(.duplicateEnumCase)
        }
        self.cases = cases.sorted()
    }
}

/// The deliberately small, closed Phase 3 schema kind vocabulary.
///
/// Nested schemas are finite inline values. There are no references, cycles,
/// unions, maps, polymorphism, defaults, floating point, or coercion.
public indirect enum FieldKind: Sendable, Hashable {
    /// An exact printable ASCII string subject to the Phase 3 string policy.
    case string

    /// An exact resource identifier whose validated value is authority-relevant.
    ///
    /// This reviewed semantic kind is the only Phase 3 path from arguments to
    /// resource policy. It is not a caller-supplied field path or host assertion.
    case resourceID

    /// An exact Boolean.
    case bool

    /// A signed 64-bit integer.
    case signedInteger

    /// An unsigned 64-bit integer.
    case unsignedInteger

    /// One exact member of a closed enum.
    case enumeration(EnumSchema)

    /// An ordered bounded sequence of one exact element kind.
    case array(FieldKind)

    /// A closed object whose fields have deterministic canonical order.
    case object(ObjectSchema)
}

/// One explicitly required or optional field in a closed object schema.
public struct FieldDefinition: Sendable, Hashable {
    /// The exact field identity.
    public let name: FieldName

    /// Whether the field must be present.
    public let requirement: FieldRequirement

    /// The only accepted structured value kind.
    public let kind: FieldKind

    /// Creates one immutable field declaration without a default value.
    public init(name: FieldName, requirement: FieldRequirement, kind: FieldKind) {
        self.name = name
        self.requirement = requirement
        self.kind = kind
    }
}

/// A closed object schema with no additional properties.
public struct ObjectSchema: Sendable, Hashable {
    /// Fields in exact deterministic ASCII-name order.
    public let fields: [FieldDefinition]

    /// Validates unique bounded fields and establishes canonical ordering.
    public init(fields: [FieldDefinition]) throws {
        guard fields.count <= SchemaLimits.maximumObjectFields else {
            throw SchemaValidationError.make(
                .schemaLimitExceeded,
                limit: SchemaLimits.maximumObjectFields
            )
        }
        var seen = Set<FieldName>()
        for field in fields where !seen.insert(field.name).inserted {
            throw SchemaValidationError.make(.duplicateSchemaField)
        }
        self.fields = fields.sorted { $0.name < $1.name }
    }
}

/// One complete, immutable, versioned inline schema tree.
public struct SchemaDefinition: Sendable, Hashable {
    /// The exact schema family identity.
    public let id: SchemaID

    /// The exact schema-model version.
    public let version: SchemaVersion

    /// The closed root object schema.
    public let root: ObjectSchema

    /// Validates a finite bounded schema tree.
    public init(id: SchemaID, version: SchemaVersion, root: ObjectSchema) throws {
        try SchemaModelValidation.validateTree(root)
        self.id = id
        self.version = version
        self.root = root
    }
}

/// One exact field occurrence in a host-parsed input object.
///
/// Objects use an array of occurrences rather than a dictionary so duplicate
/// keys remain observable and rejectable. Construction performs no validation.
public struct StructuredField: Sendable, Hashable {
    /// The exact already-syntax-validated field name.
    public let name: FieldName

    /// The exact host-parsed structured value.
    public let value: StructuredValue

    /// Creates one input occurrence without schema validation.
    public init(name: FieldName, value: StructuredValue) {
        self.name = name
        self.value = value
    }
}

/// A host-parsed structured object that preserves field occurrences.
public struct StructuredObject: Sendable, Hashable {
    /// Field occurrences in input order; validation never trusts this ordering.
    public let fields: [StructuredField]

    /// Creates unvalidated structured input without parsing or normalization.
    public init(fields: [StructuredField]) {
        self.fields = fields
    }
}

/// The closed host-parsed input value vocabulary accepted by Phase 3.
///
/// Numeric cases carry integer values, never numeric text. Textual `+1`, `01`,
/// `-0`, hexadecimal, scientific notation, NaN, Infinity, and overflow are not
/// parsed or coerced by SecureToolKit and fail as a type mismatch if supplied as
/// strings. `null` exists only so unexpected null can be rejected explicitly.
public indirect enum StructuredValue: Sendable, Hashable {
    /// An exact, untrimmed printable ASCII Swift string candidate.
    case string(String)

    /// An exact Boolean.
    case bool(Bool)

    /// An exact signed 64-bit integer.
    case signedInteger(Int64)

    /// An exact unsigned 64-bit integer.
    case unsignedInteger(UInt64)

    /// An exact raw closed-enum candidate.
    case enumeration(String)

    /// An ordered array whose ordering and duplicates are significant.
    case array([StructuredValue])

    /// A closed object whose input order is not significant.
    case object(StructuredObject)

    /// An always-rejected null marker.
    case null
}

enum SchemaModelValidation {
    static func validateRestrictedName(
        _ value: String,
        reason: SchemaValidationFailureReason,
        maximumLength: Int
    ) throws {
        let bytes = value.utf8
        guard
            !bytes.isEmpty,
            bytes.count <= maximumLength,
            let first = bytes.first,
            let last = bytes.last,
            isLowercaseASCIIAlphanumeric(first),
            isLowercaseASCIIAlphanumeric(last),
            bytes.allSatisfy({ isLowercaseASCIIAlphanumeric($0) || $0 == 0x2D })
        else {
            throw SchemaValidationError.make(reason, limit: maximumLength)
        }
    }

    static func validateTree(_ root: ObjectSchema) throws {
        var nodeCount = 1
        for field in root.fields {
            try validateKind(field.kind, depth: 1, nodeCount: &nodeCount)
        }
    }

    private static func validateKind(
        _ kind: FieldKind,
        depth: Int,
        nodeCount: inout Int
    ) throws {
        nodeCount += 1
        guard nodeCount <= SchemaLimits.maximumSchemaNodes else {
            throw SchemaValidationError.make(
                .schemaLimitExceeded,
                limit: SchemaLimits.maximumSchemaNodes
            )
        }

        switch kind {
        case .string, .resourceID, .bool, .signedInteger, .unsignedInteger, .enumeration:
            return
        case .array(let element):
            let nextDepth = depth + 1
            guard nextDepth <= SchemaLimits.maximumNestingDepth else {
                throw SchemaValidationError.make(
                    .nestingLimitExceeded,
                    limit: SchemaLimits.maximumNestingDepth
                )
            }
            try validateKind(element, depth: nextDepth, nodeCount: &nodeCount)
        case .object(let object):
            let nextDepth = depth + 1
            guard nextDepth <= SchemaLimits.maximumNestingDepth else {
                throw SchemaValidationError.make(
                    .nestingLimitExceeded,
                    limit: SchemaLimits.maximumNestingDepth
                )
            }
            for field in object.fields {
                try validateKind(field.kind, depth: nextDepth, nodeCount: &nodeCount)
            }
        }
    }

    private static func isLowercaseASCIIAlphanumeric(_ byte: UInt8) -> Bool {
        (byte >= 0x61 && byte <= 0x7A) || (byte >= 0x30 && byte <= 0x39)
    }
}
