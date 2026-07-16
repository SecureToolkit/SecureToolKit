import SecureToolKitCore
import XCTest

final class CanonicalRequestTests: XCTestCase {
    func testEquivalentInputOrderProducesIdenticalCanonicalBytes() throws {
        let original = try makePhase3Arguments(memo: "exact memo")
        let reversed = StructuredObject(fields: Array(original.fields.reversed()))

        let first = try makeCanonicalPhase3Request(arguments: original)
        let second = try makeCanonicalPhase3Request(arguments: reversed)

        XCTAssertEqual(first, second)
        XCTAssertEqual(first.canonicalBytes(), second.canonicalBytes())
    }

    func testAllRootFieldPermutationsProduceIdenticalBytes() throws {
        let fields = try makePhase3Arguments().fields
        let permutations = deterministicPermutations(fields)
        let expected = try makeCanonicalPhase3Request(arguments: StructuredObject(fields: fields))

        for permutation in permutations {
            let request = try makeCanonicalPhase3Request(
                arguments: StructuredObject(fields: permutation)
            )
            XCTAssertEqual(request.canonicalBytes(), expected.canonicalBytes())
        }
    }

    func testNestedObjectInputOrderDoesNotAffectBytes() throws {
        let nestedSchema = try ObjectSchema(fields: [
            FieldDefinition(
                name: FieldName(validating: "alpha"),
                requirement: .required,
                kind: .string
            ),
            FieldDefinition(
                name: FieldName(validating: "zulu"),
                requirement: .required,
                kind: .string
            ),
        ])
        let schema = try makePhase3Schema(
            id: "nested-order",
            fields: [
                FieldDefinition(
                    name: FieldName(validating: "object"),
                    requirement: .required,
                    kind: .object(nestedSchema)
                )
            ])
        let alpha = try phase3Field("alpha", .string("a"))
        let zulu = try phase3Field("zulu", .string("z"))
        let first = StructuredObject(fields: [
            try phase3Field("object", .object(StructuredObject(fields: [alpha, zulu])))
        ])
        let second = StructuredObject(fields: [
            try phase3Field("object", .object(StructuredObject(fields: [zulu, alpha])))
        ])

        XCTAssertEqual(
            try makeCanonicalPhase3Request(schema: schema, arguments: first).canonicalBytes(),
            try makeCanonicalPhase3Request(schema: schema, arguments: second).canonicalBytes()
        )
    }

    func testArrayOrderIsSecuritySignificant() throws {
        let first = try makePhase3Arguments()
        var secondFields = first.fields.filter { $0.name.rawValue != "recipients" }
        secondFields.append(
            try phase3Field("recipients", .array([.string("bob"), .string("alice")]))
        )

        XCTAssertNotEqual(
            try makeCanonicalPhase3Request(arguments: first).canonicalBytes(),
            try makeCanonicalPhase3Request(
                arguments: StructuredObject(fields: secondFields)
            ).canonicalBytes()
        )
    }

    func testDifferentValuesProduceDifferentCanonicalBytes() throws {
        let values: [StructuredValue] = [.signedInteger(0), .signedInteger(1), .signedInteger(-1)]
        var representations: [[UInt8]] = []
        for value in values {
            var fields = try makePhase3Arguments().fields.filter { $0.name.rawValue != "amount" }
            fields.append(try phase3Field("amount", value))
            representations.append(
                try makeCanonicalPhase3Request(
                    arguments: StructuredObject(fields: fields)
                ).canonicalBytes()
            )
        }
        XCTAssertEqual(Set(representations).count, values.count)
    }

    func testSignedAndUnsignedValuesHaveDistinctTypeTags() throws {
        let signedSchema = try makePhase3Schema(
            id: "numeric-tag",
            fields: [
                FieldDefinition(
                    name: FieldName(validating: "value"),
                    requirement: .required,
                    kind: .signedInteger
                )
            ])
        let unsignedSchema = try makePhase3Schema(
            id: "numeric-tag",
            fields: [
                FieldDefinition(
                    name: FieldName(validating: "value"),
                    requirement: .required,
                    kind: .unsignedInteger
                )
            ])
        let signed = try makeCanonicalPhase3Request(
            schema: signedSchema,
            arguments: StructuredObject(fields: [try phase3Field("value", .signedInteger(1))])
        )
        let unsigned = try makeCanonicalPhase3Request(
            schema: unsignedSchema,
            arguments: StructuredObject(fields: [try phase3Field("value", .unsignedInteger(1))])
        )
        XCTAssertNotEqual(signed.canonicalBytes(), unsigned.canonicalBytes())
    }

    func testRegistryAndDefinitionBindingsChangeCanonicalBytes() throws {
        let schema = try makePhase3Schema()
        let arguments = try makePhase3Arguments()
        let versionOne = try SchemaValidator.canonicalRequest(
            for: makePhase3Lookup(version: 1),
            schema: schema,
            proposal: makePhase3Proposal(arguments: arguments, version: 1),
            canonicalizationVersion: .v1
        )
        let versionTwo = try SchemaValidator.canonicalRequest(
            for: makePhase3Lookup(version: 2),
            schema: schema,
            proposal: makePhase3Proposal(arguments: arguments, version: 2),
            canonicalizationVersion: .v1
        )
        XCTAssertNotEqual(versionOne.canonicalBytes(), versionTwo.canonicalBytes())
        XCTAssertNotEqual(versionOne.toolVersion, versionTwo.toolVersion)
    }

    func testSchemaIdentityChangesCanonicalBytes() throws {
        let firstSchema = try makePhase3Schema(id: "schema-one")
        let secondSchema = try makePhase3Schema(id: "schema-two")
        let arguments = try makePhase3Arguments()
        let first = try makeCanonicalPhase3Request(schema: firstSchema, arguments: arguments)
        let second = try makeCanonicalPhase3Request(schema: secondSchema, arguments: arguments)
        XCTAssertNotEqual(first.canonicalBytes(), second.canonicalBytes())
    }

    func testCanonicalByteCopyCannotMutateRequest() throws {
        let request = try makeCanonicalPhase3Request()
        let original = request.canonicalBytes()
        var copy = original
        copy[0] ^= 0xFF

        XCTAssertNotEqual(copy, original)
        XCTAssertEqual(request.canonicalBytes(), original)
    }

    func testEmptyObjectHasStableDocumentedV1Vector() throws {
        let schema = try makePhase3Schema(id: "empty", fields: [])
        let lookup = try makePhase3Lookup(schemaID: "empty", schemaDefinition: schema)
        let request = try SchemaValidator.canonicalRequest(
            for: lookup,
            schema: schema,
            proposal: makePhase3Proposal(arguments: StructuredObject(fields: [])),
            canonicalizationVersion: .v1
        )
        let expected: [UInt8] = [
            0x53, 0x54, 0x4B, 0x43, 0x52, 0x51, 0x00, 0x00, 0x01,
            0x01, 0x00, 0x10,
            0x70, 0x72, 0x69, 0x6D, 0x61, 0x72, 0x79, 0x2D,
            0x72, 0x65, 0x67, 0x69, 0x73, 0x74, 0x72, 0x79,
            0x02, 0, 0, 0, 0, 0, 0, 0, 1,
            0x03, 0x00, 0x0F,
            0x70, 0x61, 0x79, 0x6D, 0x65, 0x6E, 0x74, 0x73,
            0x2E, 0x73, 0x75, 0x62, 0x6D, 0x69, 0x74,
            0x04, 0, 0, 0, 0, 0, 0, 0, 1,
            0x05, 0x00, 0x11,
            0x70, 0x61, 0x79, 0x6D, 0x65, 0x6E, 0x74, 0x73,
            0x2D, 0x73, 0x75, 0x62, 0x6D, 0x69, 0x74, 0x2D, 0x31,
            0x06, 0x00, 0x05, 0x65, 0x6D, 0x70, 0x74, 0x79,
            0x07, 0x00, 0x01,
            0x08, 0x17, 0x00, 0x00,
        ]
        XCTAssertEqual(request.canonicalBytes(), expected)
    }

    func testCanonicalRequestPublicBindingsAreExact() throws {
        let request = try makeCanonicalPhase3Request()
        XCTAssertEqual(request.registrySnapshotID.rawValue, "primary-registry")
        XCTAssertEqual(request.registrySnapshotVersion.generation, 1)
        XCTAssertEqual(request.toolID.rawValue, "payments.submit")
        XCTAssertEqual(request.toolVersion.generation, 1)
        XCTAssertEqual(request.definitionID.rawValue, "payments-submit-1")
        XCTAssertEqual(request.schemaID.rawValue, "payments-submit")
        XCTAssertEqual(request.schemaVersion, .v1)
        XCTAssertEqual(request.canonicalizationVersion, .v1)
        XCTAssertEqual(request.toolReference.definition.id, request.definitionID)
        XCTAssertEqual(request.schemaDefinition, request.toolReference.definition.schemaDefinition)
        XCTAssertEqual(request.boundResources, [ResourceID(rawValue: "invoice-1042")])
    }

    func testSameSchemaIdentityAndVersionWithDifferentContentRejects() throws {
        let bound = try makePhase3Schema(
            id: "resource-schema",
            fields: [
                FieldDefinition(
                    name: FieldName(validating: "target"),
                    requirement: .required,
                    kind: .resourceID
                )
            ]
        )
        let substituted = try makePhase3Schema(
            id: "resource-schema",
            fields: [
                FieldDefinition(
                    name: FieldName(validating: "target"),
                    requirement: .required,
                    kind: .string
                )
            ]
        )
        let arguments = StructuredObject(fields: [
            try phase3Field("target", .string("invoice-1042"))
        ])
        let lookup = try makePhase3Lookup(
            schemaID: "resource-schema",
            schemaDefinition: bound
        )

        assertSchemaError(.schemaReferenceMismatch) {
            _ = try SchemaValidator.canonicalRequest(
                for: lookup,
                schema: substituted,
                proposal: makePhase3Proposal(arguments: arguments),
                canonicalizationVersion: .v1
            )
        }
    }

    func testReviewedResourceKindDerivesExactResourcesAndDistinctBytes() throws {
        let resourceSchema = try makePhase3Schema(
            id: "typed-resource",
            fields: [
                FieldDefinition(
                    name: FieldName(validating: "target"),
                    requirement: .required,
                    kind: .resourceID
                )
            ]
        )
        let stringSchema = try makePhase3Schema(
            id: "plain-string",
            fields: [
                FieldDefinition(
                    name: FieldName(validating: "target"),
                    requirement: .required,
                    kind: .string
                )
            ]
        )
        let arguments = StructuredObject(fields: [
            try phase3Field("target", .string("invoice-1042"))
        ])
        let resourceRequest = try makeCanonicalPhase3Request(
            schema: resourceSchema,
            arguments: arguments
        )
        let stringRequest = try makeCanonicalPhase3Request(
            schema: stringSchema,
            arguments: arguments
        )

        XCTAssertEqual(resourceRequest.boundResources, [ResourceID(rawValue: "invoice-1042")])
        XCTAssertTrue(stringRequest.boundResources.isEmpty)
        XCTAssertNotEqual(resourceRequest.canonicalBytes(), stringRequest.canonicalBytes())

        let collectionSchema = try makePhase3Schema(
            id: "resource-collection",
            fields: [
                FieldDefinition(
                    name: FieldName(validating: "targets"),
                    requirement: .required,
                    kind: .array(.resourceID)
                )
            ]
        )
        let collectionRequest = try makeCanonicalPhase3Request(
            schema: collectionSchema,
            arguments: StructuredObject(fields: [
                try phase3Field(
                    "targets",
                    .array([
                        .string("invoice-2"),
                        .string("invoice-1"),
                        .string("invoice-2"),
                    ])
                )
            ])
        )
        XCTAssertEqual(
            collectionRequest.boundResources,
            [ResourceID(rawValue: "invoice-1"), ResourceID(rawValue: "invoice-2")]
        )

        for invalid in ["Invoice-1042", String(repeating: "a", count: 65)] {
            assertSchemaError(.invalidString) {
                _ = try makeCanonicalPhase3Request(
                    schema: resourceSchema,
                    arguments: StructuredObject(fields: [
                        try phase3Field("target", .string(invalid))
                    ])
                )
            }
        }
    }
}

private func deterministicPermutations<Value>(_ values: [Value]) -> [[Value]] {
    guard !values.isEmpty else { return [[]] }
    var result: [[Value]] = []
    for index in values.indices {
        var remaining = values
        let head = remaining.remove(at: index)
        for tail in deterministicPermutations(remaining) {
            result.append([head] + tail)
        }
    }
    return result
}
