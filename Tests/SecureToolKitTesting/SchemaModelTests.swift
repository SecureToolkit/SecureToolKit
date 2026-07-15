import SecureToolKitCore
import XCTest

final class SchemaModelTests: XCTestCase {
    func testSchemaAndCanonicalVersionsAreSeparateClosedTypes() throws {
        XCTAssertEqual(try SchemaVersion(validating: 1), .v1)
        XCTAssertEqual(try CanonicalizationVersion(validating: 1), .v1)
        assertSchemaError(.unsupportedSchemaVersion) {
            _ = try SchemaVersion(validating: 2)
        }
        assertSchemaError(.unsupportedCanonicalizationVersion) {
            _ = try CanonicalizationVersion(validating: 2)
        }
    }

    func testRestrictedIdentifiersAcceptExactLowercaseASCII() throws {
        XCTAssertEqual(try SchemaID(validating: "payments-submit").rawValue, "payments-submit")
        XCTAssertEqual(try FieldName(validating: "account-2").rawValue, "account-2")
        XCTAssertEqual(try EnumCaseName(validating: "high-risk").rawValue, "high-risk")
    }

    func testRestrictedIdentifiersRejectNormalizationAndUnsafeSyntax() {
        for value in ["", "Upper", " leading", "trailing ", "has.dot", "café", "-start", "end-"] {
            assertSchemaError(.invalidSchemaID) { _ = try SchemaID(validating: value) }
            assertSchemaError(.invalidFieldName) { _ = try FieldName(validating: value) }
            assertSchemaError(.invalidEnumCase) { _ = try EnumCaseName(validating: value) }
        }
    }

    func testRestrictedIdentifierLengthBoundariesAreExact() throws {
        let exact = String(repeating: "a", count: SchemaLimits.maximumNameLength)
        let excessive = exact + "a"

        XCTAssertEqual(try FieldName(validating: exact).rawValue, exact)
        assertSchemaError(.invalidFieldName) {
            _ = try FieldName(validating: excessive)
        }
    }

    func testObjectSchemaRejectsDuplicateFieldDefinitions() throws {
        let name = try FieldName(validating: "amount")
        assertSchemaError(.duplicateSchemaField) {
            _ = try ObjectSchema(fields: [
                FieldDefinition(name: name, requirement: .required, kind: .signedInteger),
                FieldDefinition(name: name, requirement: .optional, kind: .string),
            ])
        }
    }

    func testObjectSchemaSortsFieldsByExactName() throws {
        let schema = try ObjectSchema(fields: [
            FieldDefinition(
                name: FieldName(validating: "zulu"),
                requirement: .required,
                kind: .bool
            ),
            FieldDefinition(
                name: FieldName(validating: "alpha"),
                requirement: .required,
                kind: .bool
            ),
        ])
        XCTAssertEqual(schema.fields.map(\.name.rawValue), ["alpha", "zulu"])
    }

    func testEnumSchemaRejectsEmptyAndDuplicateCases() throws {
        assertSchemaError(.emptyEnum) { _ = try EnumSchema(cases: []) }
        let exact = try EnumCaseName(validating: "standard")
        assertSchemaError(.duplicateEnumCase) {
            _ = try EnumSchema(cases: [exact, exact])
        }
    }

    func testEnumSchemaSortsCasesWithoutAliases() throws {
        let schema = try EnumSchema(cases: [
            EnumCaseName(validating: "zulu"),
            EnumCaseName(validating: "alpha"),
        ])
        XCTAssertEqual(schema.cases.map(\.rawValue), ["alpha", "zulu"])
    }

    func testSchemaCollectionLimitsRejectWithoutTruncation() throws {
        let excessiveFields = try (0...SchemaLimits.maximumObjectFields).map { index in
            FieldDefinition(
                name: try phase3BoundaryFieldName(index: index),
                requirement: .required,
                kind: .bool
            )
        }
        assertSchemaError(.schemaLimitExceeded) {
            _ = try ObjectSchema(fields: excessiveFields)
        }

        let excessiveCases = try (0...SchemaLimits.maximumEnumCases).map { index in
            try phase3BoundaryEnumCaseName(index: index)
        }
        assertSchemaError(.schemaLimitExceeded) {
            _ = try EnumSchema(cases: excessiveCases)
        }
    }

    func testFiniteInlineSchemaAcceptsMaximumDepth() throws {
        var kind: FieldKind = .string
        for _ in 0..<7 { kind = .array(kind) }
        let root = try ObjectSchema(fields: [
            FieldDefinition(
                name: FieldName(validating: "value"),
                requirement: .required,
                kind: kind
            )
        ])
        XCTAssertNoThrow(
            try SchemaDefinition(
                id: SchemaID(validating: "depth-limit"),
                version: .v1,
                root: root
            )
        )
    }

    func testFiniteInlineSchemaRejectsExcessiveDepth() throws {
        var kind: FieldKind = .string
        for _ in 0..<8 { kind = .array(kind) }
        let root = try ObjectSchema(fields: [
            FieldDefinition(
                name: FieldName(validating: "value"),
                requirement: .required,
                kind: kind
            )
        ])
        assertSchemaError(.nestingLimitExceeded) {
            _ = try SchemaDefinition(id: SchemaID(validating: "too-deep"), version: .v1, root: root)
        }
    }

    func testSchemaNodeLimitRejectsWideNestedTree() throws {
        var fields: [FieldDefinition] = []
        for index in 0..<64 {
            fields.append(
                FieldDefinition(
                    name: try phase3BoundaryFieldName(index: index),
                    requirement: .required,
                    kind: .array(.array(.array(.string)))
                ))
        }
        let root = try ObjectSchema(fields: fields)
        assertSchemaError(.schemaLimitExceeded) {
            _ = try SchemaDefinition(id: SchemaID(validating: "too-wide"), version: .v1, root: root)
        }
    }

    func testBoundaryFixtureFieldNamesAreValidUniqueAndBounded() throws {
        let fieldNames = try (0...SchemaLimits.maximumObjectFields).map {
            try phase3BoundaryFieldName(index: $0)
        }
        let enumNames = try (0...SchemaLimits.maximumEnumCases).map {
            try phase3BoundaryEnumCaseName(index: $0)
        }

        XCTAssertEqual(fieldNames.last?.rawValue, "field-64")
        XCTAssertEqual(enumNames.last?.rawValue, "case-64")
        XCTAssertEqual(Set(fieldNames).count, fieldNames.count)
        XCTAssertEqual(Set(enumNames).count, enumNames.count)
        XCTAssertTrue(
            fieldNames.allSatisfy {
                $0.rawValue.utf8.count <= SchemaLimits.maximumNameLength
            })
        XCTAssertTrue(
            enumNames.allSatisfy {
                $0.rawValue.utf8.count <= SchemaLimits.maximumNameLength
            })
    }
}
