/// An opaque, immutable canonical security representation of one validated request.
///
/// This value contains deterministic registry, definition, schema, format, and
/// argument bindings only. It contains no policy, approval, authorization,
/// authenticated context, credential, callback, implementation, or execution
/// reference. Only `SchemaValidator` can construct it.
public struct CanonicalRequest: Sendable, Hashable {
    /// Privacy-safe host-collected proposal and lineage continuity.
    public let proposalAssessment: ProposalAssessmentReference
    /// The exact snapshot-bound tool definition used during validation.
    public let toolReference: ToolDefinitionReference

    /// The complete exact schema structure used during validation.
    public let schemaDefinition: SchemaDefinition

    /// The exact registry snapshot identity used for resolution.
    public let registrySnapshotID: ToolRegistrySnapshotID

    /// The exact registry snapshot generation used for resolution.
    public let registrySnapshotVersion: ToolRegistrySnapshotVersion

    /// The exact logical tool identity.
    public let toolID: ToolID

    /// The exact tool generation.
    public let toolVersion: ToolVersion

    /// The exact immutable definition identity.
    public let definitionID: ToolDefinitionID

    /// The exact schema family identity.
    public let schemaID: SchemaID

    /// The exact schema-model version.
    public let schemaVersion: SchemaVersion

    /// The exact canonical security representation version.
    public let canonicalizationVersion: CanonicalizationVersion

    /// The number of validated root fields present in the canonical request.
    public let validatedFieldCount: Int

    /// Exact resources derived from reviewed resource-valued schema nodes.
    public let boundResources: [ResourceID]

    private let representation: [UInt8]

    /// Returns an independent copy of the deterministic canonical bytes.
    ///
    /// The byte format is opaque to callers and is not a general serialization
    /// API. Mutating the returned copy cannot mutate this request.
    public func canonicalBytes() -> [UInt8] {
        representation
    }

    fileprivate init(
        lookup: ToolLookupResult,
        schema: SchemaDefinition,
        proposalAssessment: ProposalAssessmentReference,
        canonicalizationVersion: CanonicalizationVersion,
        validatedFieldCount: Int,
        canonicalValue: CanonicalValue,
        representation: [UInt8]
    ) {
        self.proposalAssessment = proposalAssessment
        toolReference = lookup.reference
        schemaDefinition = schema
        registrySnapshotID = lookup.reference.snapshotID
        registrySnapshotVersion = lookup.reference.snapshotVersion
        toolID = lookup.definition.toolID
        toolVersion = lookup.definition.version
        definitionID = lookup.definition.id
        schemaID = schema.id
        schemaVersion = schema.version
        self.canonicalizationVersion = canonicalizationVersion
        self.validatedFieldCount = validatedFieldCount
        boundResources = CanonicalRequest.collectResources(from: canonicalValue)
        self.representation = representation
    }

    private static func collectResources(from value: CanonicalValue) -> [ResourceID] {
        var resources = Set<ResourceID>()
        value.collectResources(into: &resources)
        return resources.sorted { $0.rawValue < $1.rawValue }
    }
}

/// Pure deterministic Phase 3 schema validation and canonical request creation.
public enum SchemaValidator: Sendable {
    /// Validates host-parsed structured input and returns one canonical request.
    ///
    /// The exact schema must match the resolved tool definition. Unknown fields,
    /// duplicates, missing required fields, null, type mismatch, unknown enums,
    /// invalid strings, and all resource violations throw privacy-safe errors.
    /// This function performs no parsing, I/O, policy, authorization, or execution.
    public static func canonicalRequest(
        for lookup: ToolLookupResult,
        schema: SchemaDefinition,
        proposal: ToolProposal,
        proposalAssessment: ProposalAssessmentReference,
        hostCapabilityBoundary: HostCapabilityBoundary,
        canonicalizationVersion: CanonicalizationVersion
    ) throws -> CanonicalRequest {
        guard
            proposal.toolID == lookup.definition.toolID,
            proposal.toolVersion == lookup.definition.version
        else {
            throw SchemaValidationError.make(.proposalIdentityMismatch)
        }
        guard
            lookup.definition.schemaDefinition == schema
        else {
            throw SchemaValidationError.make(.schemaReferenceMismatch)
        }
        guard proposalAssessment.proposalID == proposal.id,
            proposalAssessment.isBound(to: hostCapabilityBoundary)
        else {
            throw SchemaValidationError.make(.proposalAssessmentMismatch)
        }

        let rootPath = FieldPath()
        let canonicalFields = try validateObject(
            proposal.arguments,
            against: schema.root,
            depth: 1,
            path: rootPath
        )
        let canonicalRoot = CanonicalValue.object(canonicalFields)
        let representation = try CanonicalEncoding.encode(
            lookup: lookup,
            schema: schema,
            version: canonicalizationVersion,
            root: canonicalRoot
        )

        return CanonicalRequest(
            lookup: lookup,
            schema: schema,
            proposalAssessment: proposalAssessment,
            canonicalizationVersion: canonicalizationVersion,
            validatedFieldCount: canonicalFields.count,
            canonicalValue: canonicalRoot,
            representation: representation
        )
    }

    private static func validateObject(
        _ input: StructuredObject,
        against schema: ObjectSchema,
        depth: Int,
        path: FieldPath
    ) throws -> [CanonicalField] {
        guard depth <= SchemaLimits.maximumNestingDepth else {
            throw SchemaValidationError.make(
                .nestingLimitExceeded,
                path: path,
                limit: SchemaLimits.maximumNestingDepth
            )
        }
        guard input.fields.count <= SchemaLimits.maximumObjectFields else {
            throw SchemaValidationError.make(
                .valueLimitExceeded,
                path: path,
                limit: SchemaLimits.maximumObjectFields
            )
        }

        var seen = Set<FieldName>()
        for inputField in input.fields {
            guard seen.insert(inputField.name).inserted else {
                let duplicatePath = path.appending(.field(inputField.name))
                throw SchemaValidationError.make(
                    .duplicateInputField,
                    path: duplicatePath
                )
            }
            guard schema.fields.contains(where: { $0.name == inputField.name }) else {
                throw SchemaValidationError.make(.unknownField, path: path)
            }
        }

        var result: [CanonicalField] = []
        result.reserveCapacity(input.fields.count)
        for field in schema.fields {
            let fieldPath = path.appending(.field(field.name))
            guard let inputField = input.fields.first(where: { $0.name == field.name }) else {
                if field.requirement == .required {
                    throw SchemaValidationError.make(
                        .missingRequiredField,
                        path: fieldPath
                    )
                }
                continue
            }
            let value = try validateValue(
                inputField.value,
                against: field.kind,
                depth: depth,
                path: fieldPath
            )
            result.append(CanonicalField(name: field.name, value: value))
        }
        return result
    }

    private static func validateValue(
        _ input: StructuredValue,
        against kind: FieldKind,
        depth: Int,
        path: FieldPath
    ) throws -> CanonicalValue {
        if case .null = input {
            throw SchemaValidationError.make(.unexpectedNull, path: path)
        }

        switch (kind, input) {
        case (.string, .string(let value)):
            try validateString(value, path: path)
            return .string(value)

        case (.resourceID, .string(let value)):
            try validateString(value, path: path)
            do {
                try SchemaModelValidation.validateRestrictedName(
                    value,
                    reason: .invalidString,
                    maximumLength: SchemaLimits.maximumNameLength
                )
            } catch {
                throw SchemaValidationError.make(.invalidString, path: path)
            }
            return .resourceID(ResourceID(rawValue: value))

        case (.bool, .bool(let value)):
            return .bool(value)

        case (.signedInteger, .signedInteger(let value)):
            return .signedInteger(value)

        case (.unsignedInteger, .unsignedInteger(let value)):
            return .unsignedInteger(value)

        case (.enumeration(let enumSchema), .enumeration(let value)):
            guard enumSchema.cases.contains(where: { $0.rawValue == value }) else {
                throw SchemaValidationError.make(.unknownEnumValue, path: path)
            }
            return .enumeration(value)

        case (.array(let elementKind), .array(let values)):
            let nextDepth = depth + 1
            guard nextDepth <= SchemaLimits.maximumNestingDepth else {
                throw SchemaValidationError.make(
                    .nestingLimitExceeded,
                    path: path,
                    limit: SchemaLimits.maximumNestingDepth
                )
            }
            guard values.count <= SchemaLimits.maximumArrayElements else {
                throw SchemaValidationError.make(
                    .valueLimitExceeded,
                    path: path,
                    limit: SchemaLimits.maximumArrayElements
                )
            }
            var canonicalValues: [CanonicalValue] = []
            canonicalValues.reserveCapacity(values.count)
            for (index, value) in values.enumerated() {
                canonicalValues.append(
                    try validateValue(
                        value,
                        against: elementKind,
                        depth: nextDepth,
                        path: path.appending(.index(index))
                    )
                )
            }
            return .array(canonicalValues)

        case (.object(let objectSchema), .object(let object)):
            let nextDepth = depth + 1
            return .object(
                try validateObject(
                    object,
                    against: objectSchema,
                    depth: nextDepth,
                    path: path
                )
            )

        default:
            throw SchemaValidationError.make(.typeMismatch, path: path)
        }
    }

    private static func validateString(_ value: String, path: FieldPath) throws {
        guard value.utf8.count <= SchemaLimits.maximumStringLength else {
            throw SchemaValidationError.make(
                .invalidString,
                path: path,
                limit: SchemaLimits.maximumStringLength
            )
        }

        guard value.utf8.allSatisfy({ $0 >= 0x20 && $0 <= 0x7E }) else {
            throw SchemaValidationError.make(.invalidString, path: path)
        }
    }
}

private struct CanonicalField: Sendable, Hashable {
    let name: FieldName
    let value: CanonicalValue
}

private indirect enum CanonicalValue: Sendable, Hashable {
    case string(String)
    case resourceID(ResourceID)
    case bool(Bool)
    case signedInteger(Int64)
    case unsignedInteger(UInt64)
    case enumeration(String)
    case array([CanonicalValue])
    case object([CanonicalField])

    func collectResources(into resources: inout Set<ResourceID>) {
        switch self {
        case .resourceID(let resource):
            resources.insert(resource)
        case .array(let values):
            for value in values {
                value.collectResources(into: &resources)
            }
        case .object(let fields):
            for field in fields {
                field.value.collectResources(into: &resources)
            }
        case .string, .bool, .signedInteger, .unsignedInteger, .enumeration:
            break
        }
    }
}

private enum CanonicalEncoding {
    static func encode(
        lookup: ToolLookupResult,
        schema: SchemaDefinition,
        version: CanonicalizationVersion,
        root: CanonicalValue
    ) throws -> [UInt8] {
        var writer = CanonicalByteWriter()

        // ASCII "STKCRQ" plus a zero delimiter identifies canonical requests.
        try writer.appendBytes([0x53, 0x54, 0x4B, 0x43, 0x52, 0x51, 0x00])
        try writer.appendUInt16(version.generation)

        try writer.appendByte(0x01)
        try writer.appendShortString(lookup.reference.snapshotID.rawValue)
        try writer.appendByte(0x02)
        try writer.appendUInt64(lookup.reference.snapshotVersion.generation)
        try writer.appendByte(0x03)
        try writer.appendShortString(lookup.definition.toolID.rawValue)
        try writer.appendByte(0x04)
        try writer.appendUInt64(lookup.definition.version.generation)
        try writer.appendByte(0x05)
        try writer.appendShortString(lookup.definition.id.rawValue)
        try writer.appendByte(0x06)
        try writer.appendShortString(schema.id.rawValue)
        try writer.appendByte(0x07)
        try writer.appendUInt16(schema.version.generation)
        try writer.appendByte(0x08)
        try writer.appendValue(root)

        return writer.bytes
    }
}

private struct CanonicalByteWriter {
    private(set) var bytes: [UInt8] = []

    mutating func appendByte(_ value: UInt8) throws {
        try ensureCapacity(for: 1)
        bytes.append(value)
    }

    mutating func appendBytes(_ values: [UInt8]) throws {
        try ensureCapacity(for: values.count)
        bytes.append(contentsOf: values)
    }

    mutating func appendUInt16(_ value: UInt16) throws {
        try appendBytes([
            UInt8((value >> 8) & 0xFF),
            UInt8(value & 0xFF),
        ])
    }

    mutating func appendUInt32(_ value: UInt32) throws {
        try appendBytes([
            UInt8((value >> 24) & 0xFF),
            UInt8((value >> 16) & 0xFF),
            UInt8((value >> 8) & 0xFF),
            UInt8(value & 0xFF),
        ])
    }

    mutating func appendUInt64(_ value: UInt64) throws {
        try appendBytes([
            UInt8((value >> 56) & 0xFF),
            UInt8((value >> 48) & 0xFF),
            UInt8((value >> 40) & 0xFF),
            UInt8((value >> 32) & 0xFF),
            UInt8((value >> 24) & 0xFF),
            UInt8((value >> 16) & 0xFF),
            UInt8((value >> 8) & 0xFF),
            UInt8(value & 0xFF),
        ])
    }

    mutating func appendShortString(_ value: String) throws {
        let valueBytes = Array(value.utf8)
        guard let length = UInt16(exactly: valueBytes.count) else {
            throw SchemaValidationError.make(.canonicalSizeExceeded)
        }
        try appendUInt16(length)
        try appendBytes(valueBytes)
    }

    mutating func appendString(_ value: String) throws {
        let valueBytes = Array(value.utf8)
        guard let length = UInt32(exactly: valueBytes.count) else {
            throw SchemaValidationError.make(.canonicalSizeExceeded)
        }
        try appendUInt32(length)
        try appendBytes(valueBytes)
    }

    mutating func appendValue(_ value: CanonicalValue) throws {
        switch value {
        case .string(let string):
            try appendByte(0x10)
            try appendString(string)
        case .resourceID(let resource):
            try appendByte(0x18)
            try appendString(resource.rawValue)
        case .bool(let boolean):
            try appendByte(boolean ? 0x12 : 0x11)
        case .signedInteger(let integer):
            try appendByte(0x13)
            try appendUInt64(UInt64(bitPattern: integer))
        case .unsignedInteger(let integer):
            try appendByte(0x14)
            try appendUInt64(integer)
        case .enumeration(let enumCase):
            try appendByte(0x15)
            try appendString(enumCase)
        case .array(let values):
            try appendByte(0x16)
            try appendUInt32(UInt32(values.count))
            for element in values {
                try appendValue(element)
            }
        case .object(let fields):
            try appendByte(0x17)
            try appendUInt16(UInt16(fields.count))
            for field in fields {
                try appendShortString(field.name.rawValue)
                try appendValue(field.value)
            }
        }
    }

    private mutating func ensureCapacity(for additionalCount: Int) throws {
        guard
            additionalCount <= SchemaLimits.maximumCanonicalRequestSize,
            bytes.count <= SchemaLimits.maximumCanonicalRequestSize - additionalCount
        else {
            throw SchemaValidationError.make(
                .canonicalSizeExceeded,
                limit: SchemaLimits.maximumCanonicalRequestSize
            )
        }
    }
}
