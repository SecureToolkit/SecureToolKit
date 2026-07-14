/// A declared capability category and optional resource reference.
///
/// A caller may construct this Phase 1 value to describe an untrusted claim or
/// tool definition. Construction grants no capability. Taxonomy, normalization,
/// comparison, and intersection are completed in Phases 2 and 5.
public struct Capability: Sendable, Hashable {
    /// The claimed capability category.
    public let id: CapabilityID

    /// An optional resource reference whose meaning is intentionally deferred.
    public let resourceID: ResourceID?

    /// Creates a capability description without validating or granting it.
    public init(id: CapabilityID, resourceID: ResourceID?) {
        self.id = id
        self.resourceID = resourceID
    }
}

/// An immutable, non-executable declaration of a tool's identity and maximum claims.
///
/// Hosts may construct definitions in Phase 1, but construction does not
/// register, validate, or authorize a tool. The shell deliberately contains no
/// executable closure, endpoint, schema, or adapter. Registry and schema
/// behavior are completed in Phases 2 and 3.
public struct ToolDefinition: Sendable, Hashable {
    /// The identifier for this versioned definition.
    public let id: ToolDefinitionID

    /// The logical tool identifier declared by the host.
    public let toolID: ToolID

    /// The declared tool version.
    public let version: ToolVersion

    /// The tool's claimed maximum capabilities; Phase 1 does not interpret them.
    public let capabilities: [Capability]

    /// Creates an unregistered, unvalidated, non-executable definition value.
    public init(
        id: ToolDefinitionID,
        toolID: ToolID,
        version: ToolVersion,
        capabilities: [Capability]
    ) {
        self.id = id
        self.toolID = toolID
        self.version = version
        self.capabilities = capabilities
    }
}
