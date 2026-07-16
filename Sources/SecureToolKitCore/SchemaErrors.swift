/// Stable, privacy-safe reasons for Phase 3 schema or canonicalization failure.
///
/// Cases never contain rejected values. An error is validation evidence only;
/// it is not a policy decision, authorization, or permission to execute.
public enum SchemaValidationFailureReason: Sendable, Hashable {
    /// A schema identifier did not satisfy the exact Phase 3 syntax.
    case invalidSchemaID

    /// A schema version is not understood by this implementation.
    case unsupportedSchemaVersion

    /// A canonicalization version is not understood by this implementation.
    case unsupportedCanonicalizationVersion

    /// A field name did not satisfy the exact Phase 3 syntax.
    case invalidFieldName

    /// An enum case name did not satisfy the exact Phase 3 syntax.
    case invalidEnumCase

    /// A schema object declared the same field more than once.
    case duplicateSchemaField

    /// An enum schema declared the same exact case more than once.
    case duplicateEnumCase

    /// A closed enum schema did not declare any cases.
    case emptyEnum

    /// A deterministic schema construction limit was exceeded.
    case schemaLimitExceeded

    /// The definition's exact schema binding did not match the supplied schema.
    case schemaReferenceMismatch

    /// The proposal's exact tool identity did not match the registry resolution.
    case proposalIdentityMismatch

    /// The host-collected proposal assessment did not match the proposal or domain.
    case proposalAssessmentMismatch

    /// A structured value did not have the exact kind required by the schema.
    case typeMismatch

    /// An object supplied a field absent from its closed schema.
    case unknownField

    /// An input object supplied the same exact field more than once.
    case duplicateInputField

    /// An object omitted a field explicitly declared as required.
    case missingRequiredField

    /// A null value was supplied; Phase 3 schemas never accept null.
    case unexpectedNull

    /// A string violated the exact Unicode, control, or length policy.
    case invalidString

    /// A value was not one exact member of its closed enum schema.
    case unknownEnumValue

    /// A structured value exceeded an enforced object, array, or string limit.
    case valueLimitExceeded

    /// A value or inline schema exceeded the supported nesting depth.
    case nestingLimitExceeded

    /// The canonical security representation exceeded its byte limit.
    case canonicalSizeExceeded
}

/// One safe component in a schema-validation location.
public enum FieldPathComponent: Sendable, Hashable {
    /// A validated schema field name.
    case field(FieldName)

    /// A zero-based array element index.
    case index(Int)
}

/// A privacy-safe location within validated structured input.
///
/// Paths contain only schema-approved field names and numeric indices. Unknown
/// attacker-controlled names are never copied into an error path.
public struct FieldPath: Sendable, Hashable {
    /// The path from the root object to the failing location.
    public let components: [FieldPathComponent]

    init(components: [FieldPathComponent] = []) {
        self.components = components
    }

    func appending(_ component: FieldPathComponent) -> FieldPath {
        FieldPath(components: components + [component])
    }
}

/// A typed, privacy-safe Phase 3 validation error.
public struct SchemaValidationError: Sendable, Hashable, Error {
    /// The stable machine-readable rejection reason.
    public let reason: SchemaValidationFailureReason

    /// A safe path when the failing location is schema-known.
    public let path: FieldPath?

    /// The applicable public deterministic limit, when useful.
    public let limit: Int?
}

/// Deterministic resource limits for Phase 3 schemas and canonical requests.
///
/// Validation rejects values beyond these limits and never truncates them.
public enum SchemaLimits: Sendable {
    /// Maximum UTF-8 bytes in a schema identifier.
    public static let maximumSchemaIDLength = 64

    /// Maximum UTF-8 bytes in a field name or enum case.
    public static let maximumNameLength = 64

    /// Maximum fields in one closed object schema or input object.
    public static let maximumObjectFields = 64

    /// Maximum cases in one closed enum schema.
    public static let maximumEnumCases = 64

    /// Maximum elements in one input array.
    public static let maximumArrayElements = 64

    /// Maximum UTF-8 bytes in one validated string value.
    public static let maximumStringLength = 1_024

    /// Maximum nested object/array levels, including the root object.
    public static let maximumNestingDepth = 8

    /// Maximum total field-kind nodes in one inline schema tree.
    public static let maximumSchemaNodes = 256

    /// Maximum bytes in one complete canonical request.
    public static let maximumCanonicalRequestSize = 65_536
}

extension SchemaValidationError {
    static func make(
        _ reason: SchemaValidationFailureReason,
        path: FieldPath? = nil,
        limit: Int? = nil
    ) -> SchemaValidationError {
        SchemaValidationError(reason: reason, path: path, limit: limit)
    }
}
