/// A declared maximum capability category for a tool definition.
///
/// This immutable registry value is classification metadata only. Construction
/// does not grant the capability, authenticate host authority, express user
/// intent, evaluate policy, or authorize execution.
public struct Capability: Sendable, Hashable {
    /// The closed Phase 2 capability category.
    public let id: CapabilityID

    /// Creates a non-authoritative maximum capability declaration.
    public init(id: CapabilityID) {
        self.id = id
    }
}

/// The lifecycle of an immutable tool definition within a registry snapshot.
///
/// The host supplies lifecycle through an authorized configuration path.
/// Lifecycle controls registry eligibility only and never grants authority.
public enum ToolLifecycleState: Sendable, Hashable {
    /// The definition is eligible for ordinary exact lookup.
    case active

    /// The definition remains exactly resolvable with explicit deprecated status.
    case deprecated

    /// The definition is retained for history but rejected by ordinary lookup.
    case retired

    func permitsTransition(to next: ToolLifecycleState) -> Bool {
        switch (self, next) {
        case (.active, .active), (.active, .deprecated), (.active, .retired):
            return true
        case (.deprecated, .deprecated), (.deprecated, .retired):
            return true
        case (.retired, .retired):
            return true
        default:
            return false
        }
    }
}

/// A closed risk classification that future policy may treat as security-relevant.
///
/// The authorized host configuration supplies this classification. It does not
/// itself permit an operation or replace Phase 5 policy evaluation.
public enum ToolRiskClassification: Sendable, Hashable {
    /// The host classifies the tool's maximum risk as low.
    case low

    /// The host classifies the tool's maximum risk as moderate.
    case moderate

    /// The host classifies the tool's maximum risk as high.
    case high

    /// The host classifies the tool's maximum risk as critical.
    case critical
}

/// A closed classification of the tool's possible side-effect category.
///
/// It is security-relevant registry metadata but never a grant or execution
/// mechanism. The host must classify the definition explicitly.
public enum ToolSideEffectClassification: Sendable, Hashable {
    /// The tool is declared not to mutate host or external state.
    case readOnly

    /// The tool may perform a mutation intended to be directly reversible.
    case reversibleMutation

    /// The tool may perform a mutation that is not directly reversible.
    case irreversibleMutation

    /// The tool may communicate outside the host trust boundary.
    case externalCommunication

    /// The tool may cause a financial side effect.
    case financial
}

/// A closed classification of the reversibility of possible side effects.
///
/// It is host-supplied security metadata and cannot authorize a tool.
public enum ToolReversibilityClassification: Sendable, Hashable {
    /// Reversibility is not applicable to the declared effect.
    case notApplicable

    /// The effect is declared directly reversible.
    case reversible

    /// The effect is not reversible but may have a compensating operation.
    case compensatable

    /// The effect is declared irreversible.
    case irreversible
}

/// Typed security-relevant classifications for one tool definition.
///
/// An authorized host configuration supplies all fields explicitly. The values
/// may constrain future policy but never expand capability or grant authority.
public struct ToolSecurityMetadata: Sendable, Hashable {
    /// The declared maximum risk classification.
    public let risk: ToolRiskClassification

    /// The declared side-effect classification.
    public let sideEffect: ToolSideEffectClassification

    /// The declared reversibility classification.
    public let reversibility: ToolReversibilityClassification

    /// Creates explicit security classifications without evaluating policy.
    public init(
        risk: ToolRiskClassification,
        sideEffect: ToolSideEffectClassification,
        reversibility: ToolReversibilityClassification
    ) {
        self.risk = risk
        self.sideEffect = sideEffect
        self.reversibility = reversibility
    }
}

/// Bounded human-facing metadata that is never authoritative.
///
/// Phase 2 accepts exact printable ASCII without leading or trailing spaces to
/// exclude controls, bidirectional markers, and hidden normalization. Hosts own
/// localization outside registry identity and policy. Display text never grants
/// capability or authority.
public struct ToolDisplayMetadata: Sendable, Hashable {
    /// The bounded safe display title.
    public let title: String

    /// The bounded safe human-facing summary.
    public let safeSummary: String

    /// Validates exact, nonempty, printable ASCII display metadata.
    public init(title: String, safeSummary: String) throws {
        try ToolRegistryValidation.validateDisplayText(
            title,
            field: .displayTitle,
            maximumLength: ToolRegistryLimits.maximumDisplayTitleLength
        )
        try ToolRegistryValidation.validateDisplayText(
            safeSummary,
            field: .safeSummary,
            maximumLength: ToolRegistryLimits.maximumSafeSummaryLength
        )
        self.title = title
        self.safeSummary = safeSummary
    }
}

/// Non-authoritative descriptive metadata for a tool definition.
///
/// It contains only an optional typed documentation identifier, never a URL,
/// endpoint, free-form dictionary, credential, or executable selector.
public struct ToolDescriptiveMetadata: Sendable, Hashable {
    /// An optional host-owned documentation reference identifier.
    public let documentationReferenceID: DocumentationReferenceID?

    /// Creates descriptive metadata that grants no authority.
    public init(documentationReferenceID: DocumentationReferenceID?) {
        self.documentationReferenceID = documentationReferenceID
    }
}

/// Explicitly separated metadata categories for a tool definition.
///
/// Security fields may constrain future policy. Display and descriptive fields
/// are never policy authority and cannot expand the definition's maximum
/// capabilities.
public struct ToolMetadata: Sendable, Hashable {
    /// Security-relevant closed classifications.
    public let security: ToolSecurityMetadata

    /// Non-authoritative human-facing metadata.
    public let display: ToolDisplayMetadata

    /// Non-authoritative descriptive metadata.
    public let descriptive: ToolDescriptiveMetadata

    /// Creates a typed metadata bundle without granting authority.
    public init(
        security: ToolSecurityMetadata,
        display: ToolDisplayMetadata,
        descriptive: ToolDescriptiveMetadata
    ) {
        self.security = security
        self.display = display
        self.descriptive = descriptive
    }
}

/// An immutable, non-executable declaration published in a registry snapshot.
///
/// An authorized host configuration path supplies definitions. The type stores
/// exact identity, lifecycle, complete immutable schema, maximum capability
/// classifications, and typed metadata only. It contains no canonical arguments,
/// policy, authorization state, endpoint, URL, callback, closure, or executor.
public struct ToolDefinition: Sendable, Hashable {
    /// The host-supplied identity of this immutable definition.
    public let id: ToolDefinitionID

    /// The exact logical tool identifier.
    public let toolID: ToolID

    /// The exact numeric tool version.
    public let version: ToolVersion

    /// The explicit lifecycle state in the containing snapshot.
    public let lifecycle: ToolLifecycleState

    /// The complete exact immutable schema required by this definition.
    public let schemaDefinition: SchemaDefinition

    /// The exact schema identity and version derived from the complete definition.
    public var schemaReference: SchemaReference {
        SchemaReference(id: schemaDefinition.id, version: schemaDefinition.version)
    }

    /// Sorted unique maximum capability declarations, never granted capabilities.
    public let maximumCapabilities: [Capability]

    /// Typed security, display, and descriptive metadata.
    public let metadata: ToolMetadata

    /// Creates a validated, unpublished, non-authoritative definition value.
    ///
    /// Empty, duplicate, or excessive capability declarations fail closed.
    public init(
        id: ToolDefinitionID,
        toolID: ToolID,
        version: ToolVersion,
        lifecycle: ToolLifecycleState,
        schemaDefinition: SchemaDefinition,
        maximumCapabilities: [Capability],
        metadata: ToolMetadata
    ) throws {
        guard !maximumCapabilities.isEmpty else {
            throw ToolRegistryError.make(.emptyCapabilitySet, field: .capabilities)
        }
        guard
            maximumCapabilities.count <= ToolRegistryLimits.maximumCapabilitiesPerDefinition
        else {
            throw ToolRegistryError.make(
                .registryLimitExceeded,
                field: .capabilities,
                limit: ToolRegistryLimits.maximumCapabilitiesPerDefinition
            )
        }

        var seenCapabilities = Set<CapabilityID>()
        for capability in maximumCapabilities {
            guard seenCapabilities.insert(capability.id).inserted else {
                throw ToolRegistryError.make(.duplicateCapability, field: .capabilities)
            }
        }

        self.id = id
        self.toolID = toolID
        self.version = version
        self.lifecycle = lifecycle
        self.schemaDefinition = schemaDefinition
        self.maximumCapabilities = maximumCapabilities.sorted {
            $0.id.rawValue < $1.id.rawValue
        }
        self.metadata = metadata
    }

    func hasSameRegistrationContent(as other: ToolDefinition) -> Bool {
        id == other.id
            && toolID == other.toolID
            && version == other.version
            && schemaDefinition == other.schemaDefinition
            && maximumCapabilities == other.maximumCapabilities
            && metadata == other.metadata
    }
}
