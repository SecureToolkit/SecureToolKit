import SecureToolKitCore

func makeMetadata(
    title: String = "Submit Payment",
    summary: String = "Submits one configured payment",
    risk: ToolRiskClassification = .high,
    sideEffect: ToolSideEffectClassification = .financial,
    reversibility: ToolReversibilityClassification = .compensatable
) throws -> ToolMetadata {
    ToolMetadata(
        security: ToolSecurityMetadata(
            risk: risk,
            sideEffect: sideEffect,
            reversibility: reversibility
        ),
        display: try ToolDisplayMetadata(title: title, safeSummary: summary),
        descriptive: ToolDescriptiveMetadata(documentationReferenceID: nil)
    )
}

func makeDefinition(
    id: String = "payments-submit-1",
    toolID: String = "payments.submit",
    version: UInt64 = 1,
    lifecycle: ToolLifecycleState = .active,
    schemaID: String = "payments-submit",
    capabilities: [CapabilityID] = [.financialTransfer],
    title: String = "Submit Payment"
) throws -> ToolDefinition {
    try ToolDefinition(
        id: ToolDefinitionID(validating: id),
        toolID: ToolID(validating: toolID),
        version: ToolVersion(generation: version),
        lifecycle: lifecycle,
        schemaReference: SchemaReference(
            id: SchemaID(validating: schemaID),
            version: .v1
        ),
        maximumCapabilities: capabilities.map(Capability.init(id:)),
        metadata: makeMetadata(title: title)
    )
}

func makeInitialSnapshot(
    definitions: [ToolDefinition],
    snapshotID: String = "primary-registry"
) throws -> ToolRegistrySnapshot {
    var draft = ToolRegistryDraft()
    for definition in definitions {
        try draft.add(definition)
    }
    return try draft.publishInitial(
        snapshotID: ToolRegistrySnapshotID(validating: snapshotID),
        version: ToolRegistrySnapshotVersion(generation: 1)
    )
}

func makeSuccessorSnapshot(
    definitions: [ToolDefinition],
    replacing previous: ToolRegistrySnapshot
) throws -> ToolRegistrySnapshot {
    var draft = ToolRegistryDraft()
    for definition in definitions {
        try draft.add(definition)
    }
    return try draft.publishSuccessor(
        snapshotID: previous.id,
        version: ToolRegistrySnapshotVersion(generation: previous.version.generation + 1),
        replacing: previous
    )
}
