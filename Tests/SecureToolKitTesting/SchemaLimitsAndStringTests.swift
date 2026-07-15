import SecureToolKitCore
import XCTest

final class SchemaLimitsAndStringTests: XCTestCase {
    func testStringAcceptsPrintableASCIIWithoutTrimming() throws {
        let values = ["", " leading", "trailing ", "symbols-_.!", "  "]
        let schema = try makePhase3Schema(
            id: "string-policy",
            fields: [
                FieldDefinition(
                    name: FieldName(validating: "value"),
                    requirement: .required,
                    kind: .string
                )
            ])
        for value in values {
            let request = try makeCanonicalPhase3Request(
                schema: schema,
                arguments: StructuredObject(fields: [try phase3Field("value", .string(value))])
            )
            XCTAssertFalse(request.canonicalBytes().isEmpty)
        }
    }

    func testUnicodeValuesRejectWithoutNormalization() throws {
        let schema = try makePhase3Schema(
            id: "unicode-exact",
            fields: [
                FieldDefinition(
                    name: FieldName(validating: "value"),
                    requirement: .required,
                    kind: .string
                )
            ])
        for value in ["é", "é", "😀", " "] {
            assertSchemaError(.invalidString) {
                _ = try makeCanonicalPhase3Request(
                    schema: schema,
                    arguments: StructuredObject(fields: [try phase3Field("value", .string(value))])
                )
            }
        }
    }

    func testStringRejectsControlsFormatPrivateUseAndEmbeddedNull() throws {
        let schema = try makePhase3Schema(
            id: "string-reject",
            fields: [
                FieldDefinition(
                    name: FieldName(validating: "value"),
                    requirement: .required,
                    kind: .string
                )
            ])
        for value in ["line\nbreak", "tab\tvalue", "nul\0value", "bidi‮", "private"] {
            assertSchemaError(.invalidString) {
                _ = try makeCanonicalPhase3Request(
                    schema: schema,
                    arguments: StructuredObject(fields: [try phase3Field("value", .string(value))])
                )
            }
        }
    }

    func testStringUTF8ByteBoundaryIsExact() throws {
        let schema = try makePhase3Schema(
            id: "string-bound",
            fields: [
                FieldDefinition(
                    name: FieldName(validating: "value"),
                    requirement: .required,
                    kind: .string
                )
            ])
        let exact = String(repeating: "a", count: SchemaLimits.maximumStringLength)
        let excessive = exact + "a"
        XCTAssertNoThrow(
            try makeCanonicalPhase3Request(
                schema: schema,
                arguments: StructuredObject(fields: [try phase3Field("value", .string(exact))])
            ))
        assertSchemaError(.invalidString) {
            _ = try makeCanonicalPhase3Request(
                schema: schema,
                arguments: StructuredObject(fields: [try phase3Field("value", .string(excessive))])
            )
        }
    }

    func testArrayBoundaryOrderingAndDuplicates() throws {
        let schema = try makePhase3Schema(
            id: "array-bound",
            fields: [
                FieldDefinition(
                    name: FieldName(validating: "values"),
                    requirement: .required,
                    kind: .array(.bool)
                )
            ])
        let exact = Array(
            repeating: StructuredValue.bool(true),
            count: SchemaLimits.maximumArrayElements
        )
        XCTAssertNoThrow(
            try makeCanonicalPhase3Request(
                schema: schema,
                arguments: StructuredObject(fields: [try phase3Field("values", .array(exact))])
            ))
        let excessive = exact + [.bool(false)]
        assertSchemaError(.valueLimitExceeded) {
            _ = try makeCanonicalPhase3Request(
                schema: schema,
                arguments: StructuredObject(fields: [try phase3Field("values", .array(excessive))])
            )
        }
    }

    func testObjectInputFieldLimitRejectsBeforeCanonicalization() throws {
        var fields: [StructuredField] = []
        for index in 0...SchemaLimits.maximumObjectFields {
            fields.append(
                StructuredField(
                    name: try phase3BoundaryFieldName(index: index),
                    value: .bool(true)
                )
            )
        }
        let schema = try makePhase3Schema(id: "object-bound", fields: [])
        assertSchemaError(.valueLimitExceeded) {
            _ = try makeCanonicalPhase3Request(
                schema: schema,
                arguments: StructuredObject(fields: fields)
            )
        }
    }

    func testCanonicalSizeLimitRejectsWithoutTruncation() throws {
        let schema = try makePhase3Schema(
            id: "canonical-bound",
            fields: [
                FieldDefinition(
                    name: FieldName(validating: "values"),
                    requirement: .required,
                    kind: .array(.array(.string))
                )
            ])
        let string = String(repeating: "a", count: SchemaLimits.maximumStringLength)
        let inner = StructuredValue.array(
            Array(
                repeating: StructuredValue.string(string),
                count: SchemaLimits.maximumArrayElements
            )
        )
        let outer = Array(repeating: inner, count: 2)
        assertSchemaError(.canonicalSizeExceeded) {
            _ = try makeCanonicalPhase3Request(
                schema: schema,
                arguments: StructuredObject(fields: [try phase3Field("values", .array(outer))])
            )
        }
    }

    func testValueAtMaximumNestingDepthValidates() throws {
        var kind: FieldKind = .string
        var value = StructuredValue.string("value")
        for _ in 0..<7 {
            kind = .array(kind)
            value = .array([value])
        }
        let schema = try makePhase3Schema(
            id: "value-depth",
            fields: [
                FieldDefinition(
                    name: FieldName(validating: "value"),
                    requirement: .required,
                    kind: kind
                )
            ])
        XCTAssertNoThrow(
            try makeCanonicalPhase3Request(
                schema: schema,
                arguments: StructuredObject(fields: [try phase3Field("value", value)])
            )
        )
    }

    func testPhase3PublicValuesAreSendable() {
        requirePhase3Sendable(SchemaID.self)
        requirePhase3Sendable(SchemaVersion.self)
        requirePhase3Sendable(CanonicalizationVersion.self)
        requirePhase3Sendable(SchemaReference.self)
        requirePhase3Sendable(FieldName.self)
        requirePhase3Sendable(EnumCaseName.self)
        requirePhase3Sendable(FieldRequirement.self)
        requirePhase3Sendable(EnumSchema.self)
        requirePhase3Sendable(FieldKind.self)
        requirePhase3Sendable(FieldDefinition.self)
        requirePhase3Sendable(ObjectSchema.self)
        requirePhase3Sendable(SchemaDefinition.self)
        requirePhase3Sendable(StructuredField.self)
        requirePhase3Sendable(StructuredObject.self)
        requirePhase3Sendable(StructuredValue.self)
        requirePhase3Sendable(SchemaValidationError.self)
        requirePhase3Sendable(CanonicalRequest.self)
    }

    private func requirePhase3Sendable<Value: Sendable>(_: Value.Type) {}
}
