import SecureToolKitCore
import XCTest

final class SchemaValidationTests: XCTestCase {
    func testCompleteExactInputValidates() throws {
        let request = try makeCanonicalPhase3Request()
        XCTAssertEqual(request.validatedFieldCount, 5)
        XCTAssertFalse(request.canonicalBytes().isEmpty)
    }

    func testExplicitOptionalFieldMayBeAbsentWithoutDefault() throws {
        let absent = try makeCanonicalPhase3Request()
        let present = try makeCanonicalPhase3Request(arguments: makePhase3Arguments(memo: ""))
        XCTAssertEqual(absent.validatedFieldCount, 5)
        XCTAssertEqual(present.validatedFieldCount, 6)
        XCTAssertNotEqual(absent.canonicalBytes(), present.canonicalBytes())
    }

    func testUnknownTopLevelFieldFailsClosed() throws {
        var fields = try makePhase3Arguments().fields
        fields.append(try phase3Field("unexpected", .bool(true)))
        assertSchemaError(.unknownField) {
            _ = try makeCanonicalPhase3Request(arguments: StructuredObject(fields: fields))
        }
    }

    func testUnknownNestedFieldFailsClosed() throws {
        var fields = try makePhase3Arguments().fields.filter { $0.name.rawValue != "details" }
        fields.append(
            try phase3Field(
                "details",
                .object(
                    StructuredObject(fields: [
                        try phase3Field("reference", .string("invoice")),
                        try phase3Field("unexpected", .string("hidden")),
                    ]))))
        assertSchemaError(.unknownField) {
            _ = try makeCanonicalPhase3Request(arguments: StructuredObject(fields: fields))
        }
    }

    func testDuplicateTopLevelFieldFailsClosed() throws {
        var fields = try makePhase3Arguments().fields
        fields.append(try phase3Field("amount", .signedInteger(43)))
        assertSchemaError(.duplicateInputField) {
            _ = try makeCanonicalPhase3Request(arguments: StructuredObject(fields: fields))
        }
    }

    func testDuplicateNestedFieldFailsClosed() throws {
        var fields = try makePhase3Arguments().fields.filter { $0.name.rawValue != "details" }
        fields.append(
            try phase3Field(
                "details",
                .object(
                    StructuredObject(fields: [
                        try phase3Field("reference", .string("one")),
                        try phase3Field("reference", .string("two")),
                    ]))))
        assertSchemaError(.duplicateInputField) {
            _ = try makeCanonicalPhase3Request(arguments: StructuredObject(fields: fields))
        }
    }

    func testMissingRequiredFieldFailsClosed() throws {
        let fields = try makePhase3Arguments().fields.filter { $0.name.rawValue != "amount" }
        assertSchemaError(.missingRequiredField) {
            _ = try makeCanonicalPhase3Request(arguments: StructuredObject(fields: fields))
        }
    }

    func testUnexpectedNullFailsForRequiredAndOptionalFields() throws {
        for name in ["amount", "memo"] {
            var fields = try makePhase3Arguments().fields.filter { $0.name.rawValue != name }
            fields.append(try phase3Field(name, .null))
            assertSchemaError(.unexpectedNull) {
                _ = try makeCanonicalPhase3Request(arguments: StructuredObject(fields: fields))
            }
        }
    }

    func testExactTypeMismatchFailsWithoutCoercion() throws {
        let replacements: [StructuredValue] = [
            .string("42"), .unsignedInteger(42), .bool(true), .enumeration("42"),
        ]
        for replacement in replacements {
            var fields = try makePhase3Arguments().fields.filter { $0.name.rawValue != "amount" }
            fields.append(try phase3Field("amount", replacement))
            assertSchemaError(.typeMismatch) {
                _ = try makeCanonicalPhase3Request(arguments: StructuredObject(fields: fields))
            }
        }
    }

    func testAmbiguousNumericTextFailsAsTypeMismatch() throws {
        let ambiguous = [
            "+1", "01", "001", "-0", " 1", "1 ", "0x1", "0o1", "1e2", "NaN",
            "Infinity", "18446744073709551616",
        ]
        for text in ambiguous {
            let schema = try SchemaDefinition(
                id: SchemaID(validating: "number"),
                version: .v1,
                root: ObjectSchema(fields: [
                    FieldDefinition(
                        name: FieldName(validating: "value"),
                        requirement: .required,
                        kind: .signedInteger
                    )
                ])
            )
            let arguments = StructuredObject(fields: [try phase3Field("value", .string(text))])
            assertSchemaError(.typeMismatch) {
                _ = try SchemaValidator.canonicalRequest(
                    for: makePhase3Lookup(schemaID: "number", schemaDefinition: schema),
                    schema: schema,
                    proposal: makePhase3Proposal(arguments: arguments),
                    canonicalizationVersion: .v1
                )
            }
        }
    }

    func testSignedAndUnsignedIntegerBoundariesValidate() throws {
        let fields = [
            FieldDefinition(
                name: try FieldName(validating: "signed-max"),
                requirement: .required,
                kind: .signedInteger
            ),
            FieldDefinition(
                name: try FieldName(validating: "signed-min"),
                requirement: .required,
                kind: .signedInteger
            ),
            FieldDefinition(
                name: try FieldName(validating: "unsigned-max"),
                requirement: .required,
                kind: .unsignedInteger
            ),
        ]
        let schema = try makePhase3Schema(id: "integer-bounds", fields: fields)
        let arguments = StructuredObject(fields: [
            try phase3Field("signed-max", .signedInteger(Int64.max)),
            try phase3Field("signed-min", .signedInteger(Int64.min)),
            try phase3Field("unsigned-max", .unsignedInteger(UInt64.max)),
        ])
        XCTAssertNoThrow(
            try SchemaValidator.canonicalRequest(
                for: makePhase3Lookup(
                    schemaID: "integer-bounds",
                    schemaDefinition: schema
                ),
                schema: schema,
                proposal: makePhase3Proposal(arguments: arguments),
                canonicalizationVersion: .v1
            ))
    }

    func testUnknownEnumsCaseWhitespaceAndAliasesFail() throws {
        for value in ["unknown", "Standard", " standard", "standard ", "std"] {
            var fields = try makePhase3Arguments().fields.filter { $0.name.rawValue != "mode" }
            fields.append(try phase3Field("mode", .enumeration(value)))
            assertSchemaError(.unknownEnumValue) {
                _ = try makeCanonicalPhase3Request(arguments: StructuredObject(fields: fields))
            }
        }
    }

    func testSchemaReferenceMismatchFailsBeforeValueValidation() throws {
        let schema = try makePhase3Schema(id: "different-schema")
        assertSchemaError(.schemaReferenceMismatch) {
            _ = try SchemaValidator.canonicalRequest(
                for: makePhase3Lookup(schemaID: "payments-submit"),
                schema: schema,
                proposal: makePhase3Proposal(arguments: StructuredObject(fields: [])),
                canonicalizationVersion: .v1
            )
        }
    }

    func testProposalIdentityMismatchFailsBeforeValueValidation() throws {
        let lookup = try makePhase3Lookup()
        let proposal = try makePhase3Proposal(
            arguments: StructuredObject(fields: []),
            toolID: "calendar.create-draft"
        )
        assertSchemaError(.proposalIdentityMismatch) {
            _ = try SchemaValidator.canonicalRequest(
                for: lookup,
                schema: makePhase3Schema(),
                proposal: proposal,
                canonicalizationVersion: .v1
            )
        }
    }
}
