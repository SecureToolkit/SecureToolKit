import SecureToolKitCore
import XCTest

func phase3Field(_ name: String, _ value: StructuredValue) throws -> StructuredField {
    StructuredField(name: try FieldName(validating: name), value: value)
}

func phase3BoundaryFieldName(index: Int) throws -> FieldName {
    try FieldName(validating: phase3BoundaryName(prefix: "field", index: index))
}

func phase3BoundaryEnumCaseName(index: Int) throws -> EnumCaseName {
    try EnumCaseName(validating: phase3BoundaryName(prefix: "case", index: index))
}

private func phase3BoundaryName(prefix: String, index: Int) -> String {
    prefix + "-" + String(index)
}

func makePhase3Schema(
    id: String = "payments-submit",
    fields: [FieldDefinition]? = nil
) throws -> SchemaDefinition {
    let enumSchema = try EnumSchema(cases: [
        EnumCaseName(validating: "standard"),
        EnumCaseName(validating: "urgent"),
    ])
    let details = try ObjectSchema(fields: [
        FieldDefinition(
            name: FieldName(validating: "reference"),
            requirement: .required,
            kind: .resourceID
        )
    ])
    let defaultFields = [
        FieldDefinition(
            name: try FieldName(validating: "amount"),
            requirement: .required,
            kind: .signedInteger
        ),
        FieldDefinition(
            name: try FieldName(validating: "approved"),
            requirement: .required,
            kind: .bool
        ),
        FieldDefinition(
            name: try FieldName(validating: "details"),
            requirement: .required,
            kind: .object(details)
        ),
        FieldDefinition(
            name: try FieldName(validating: "memo"),
            requirement: .optional,
            kind: .string
        ),
        FieldDefinition(
            name: try FieldName(validating: "mode"),
            requirement: .required,
            kind: .enumeration(enumSchema)
        ),
        FieldDefinition(
            name: try FieldName(validating: "recipients"),
            requirement: .required,
            kind: .array(.string)
        ),
    ]
    return try SchemaDefinition(
        id: SchemaID(validating: id),
        version: .v1,
        root: ObjectSchema(fields: fields ?? defaultFields)
    )
}

func makePhase3Arguments(memo: String? = nil) throws -> StructuredObject {
    var fields = [
        try phase3Field("amount", .signedInteger(42)),
        try phase3Field("approved", .bool(true)),
        try phase3Field(
            "details",
            .object(
                StructuredObject(fields: [
                    try phase3Field("reference", .string("invoice-1042"))
                ]))
        ),
        try phase3Field("mode", .enumeration("standard")),
        try phase3Field("recipients", .array([.string("alice"), .string("bob")])),
    ]
    if let memo {
        fields.append(try phase3Field("memo", .string(memo)))
    }
    return StructuredObject(fields: fields)
}

func makePhase3Lookup(
    schemaID: String = "payments-submit",
    schemaDefinition: SchemaDefinition? = nil,
    toolID: String = "payments.submit",
    version: UInt64 = 1
) throws -> ToolLookupResult {
    let resolvedSchema = try schemaDefinition ?? makePhase3Schema(id: schemaID)
    let definition = try makeDefinition(
        toolID: toolID,
        version: version,
        schemaID: schemaID,
        schemaDefinition: resolvedSchema
    )
    let snapshot = try makeInitialSnapshot(definitions: [definition])
    return try snapshot.lookup(toolID: definition.toolID, version: definition.version)
}

func makePhase3Proposal(
    arguments: StructuredObject,
    toolID: String = "payments.submit",
    version: UInt64 = 1
) throws -> ToolProposal {
    ToolProposal(
        id: ProposalID(rawValue: "proposal-phase-3"),
        toolID: try ToolID(validating: toolID),
        toolVersion: try ToolVersion(generation: version),
        arguments: arguments,
        provenance: Provenance(source: .model, trustClass: .untrusted),
        influences: []
    )
}

func makePhase3ProposalAssessment(
    proposal: ToolProposal,
    id: String = "assessment-phase-3",
    provenanceIDs: [ProvenanceID]? = nil,
    influenceCollectionIDs: [CollectionBoundaryID]? = nil,
    capabilityBoundary: HostCapabilityBoundary = phase4HostCapabilityBoundary
) throws -> ProposalAssessmentReference {
    try ProposalAssessmentValidator.validate(
        ProposalAssessmentClaim(
            id: ProposalAssessmentID(validating: id),
            proposalID: proposal.id,
            provenanceIDs: try provenanceIDs ?? [ProvenanceID(validating: "provenance-1")],
            influenceCollectionIDs: try influenceCollectionIDs
                ?? [CollectionBoundaryID(validating: "collector-main")]
        ),
        proposal: proposal,
        hostCapabilityBoundary: capabilityBoundary
    )
}

func canonicalPhase3Request(
    for lookup: ToolLookupResult,
    schema: SchemaDefinition,
    proposal: ToolProposal,
    capabilityBoundary: HostCapabilityBoundary = phase4HostCapabilityBoundary,
    canonicalizationVersion: CanonicalizationVersion
) throws -> CanonicalRequest {
    try SchemaValidator.canonicalRequest(
        for: lookup,
        schema: schema,
        proposal: proposal,
        proposalAssessment: makePhase3ProposalAssessment(
            proposal: proposal,
            capabilityBoundary: capabilityBoundary
        ),
        hostCapabilityBoundary: capabilityBoundary,
        canonicalizationVersion: canonicalizationVersion
    )
}

func makeCanonicalPhase3Request(
    schema: SchemaDefinition? = nil,
    arguments: StructuredObject? = nil,
    capabilityBoundary: HostCapabilityBoundary = phase4HostCapabilityBoundary
) throws -> CanonicalRequest {
    let resolvedSchema: SchemaDefinition
    if let schema {
        resolvedSchema = schema
    } else {
        resolvedSchema = try makePhase3Schema()
    }
    let resolvedArguments: StructuredObject
    if let arguments {
        resolvedArguments = arguments
    } else {
        resolvedArguments = try makePhase3Arguments()
    }
    let proposal = try makePhase3Proposal(arguments: resolvedArguments)
    return try SchemaValidator.canonicalRequest(
        for: makePhase3Lookup(
            schemaID: resolvedSchema.id.rawValue,
            schemaDefinition: resolvedSchema
        ),
        schema: resolvedSchema,
        proposal: proposal,
        proposalAssessment: makePhase3ProposalAssessment(
            proposal: proposal,
            capabilityBoundary: capabilityBoundary
        ),
        hostCapabilityBoundary: capabilityBoundary,
        canonicalizationVersion: .v1
    )
}

func assertSchemaError(
    _ expected: SchemaValidationFailureReason,
    file: StaticString = #filePath,
    line: UInt = #line,
    _ operation: () throws -> Void
) {
    do {
        try operation()
        XCTFail("Expected SchemaValidationError", file: file, line: line)
    } catch let error as SchemaValidationError {
        XCTAssertEqual(error.reason, expected, file: file, line: line)
    } catch {
        XCTFail("Expected SchemaValidationError", file: file, line: line)
    }
}
