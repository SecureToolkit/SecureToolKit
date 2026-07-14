/// Stable, machine-readable reasons for Tool Registry failure.
///
/// Cases never embed attacker-controlled input. Callers may use them for safe
/// control flow, but an error grants no authority and is not a policy decision.
public enum ToolRegistryFailureReason: Sendable, Hashable {
    /// A tool identifier did not satisfy the exact Phase 2 syntax.
    case invalidToolID

    /// A tool version was not a canonical positive generation.
    case invalidToolVersion

    /// A tool-definition identifier did not satisfy its exact syntax.
    case invalidDefinitionID

    /// A registry snapshot identifier did not satisfy its exact syntax.
    case invalidSnapshotID

    /// A registry snapshot version was not valid for the requested publication.
    case invalidSnapshotVersion

    /// Two definitions claimed the same exact tool and version.
    case duplicateToolIdentity

    /// Two definitions reused one definition identifier.
    case duplicateDefinitionID

    /// More than one definition could satisfy an exact lookup.
    case ambiguousDefinition

    /// No definition exists for the exact tool identifier.
    case unknownTool

    /// The tool exists, but the exact requested version does not.
    case unknownToolVersion

    /// No definition exists for an exact definition identifier.
    case unknownDefinition

    /// The exact definition exists but is retired from ordinary lookup.
    case retiredDefinition

    /// A snapshot-bound reference was used with another snapshot.
    case staleSnapshot

    /// A reference or successor changed immutable definition identity or content.
    case definitionReferenceMismatch

    /// A lifecycle transition, removal, or initial lifecycle was not permitted.
    case invalidLifecycleTransition

    /// A capability identifier was outside the closed Phase 2 vocabulary.
    case invalidCapability

    /// A definition omitted all maximum capability declarations.
    case emptyCapabilitySet

    /// A definition repeated one maximum capability declaration.
    case duplicateCapability

    /// Typed metadata violated its deterministic construction contract.
    case metadataViolation

    /// A deterministic registry resource bound was exceeded.
    case registryLimitExceeded

    /// Complete publication failed without producing a partial snapshot.
    case publicationRejected
}

/// Safe field categories associated with Tool Registry failures.
///
/// These categories contain no raw input and grant no authority.
public enum ToolRegistryField: Sendable, Hashable {
    /// The failure concerns a tool identifier.
    case toolID

    /// The failure concerns a tool version.
    case toolVersion

    /// The failure concerns a tool-definition identifier.
    case definitionID

    /// The failure concerns a registry snapshot identifier.
    case snapshotID

    /// The failure concerns a registry snapshot version.
    case snapshotVersion

    /// The failure concerns definition lifecycle state.
    case lifecycle

    /// The failure concerns capability declarations.
    case capabilities

    /// The failure concerns a display title.
    case displayTitle

    /// The failure concerns a safe display summary.
    case safeSummary

    /// The failure concerns a documentation reference identifier.
    case documentationReference

    /// The failure concerns the number of definitions.
    case definitions

    /// The failure concerns a snapshot-bound definition reference.
    case definitionReference

    /// The failure concerns complete publication.
    case publication
}

/// A privacy-safe Tool Registry error.
///
/// The registry constructs this value. It exposes a stable reason, an optional
/// safe field category, and an optional public limit, but never includes the raw
/// rejected identifier, metadata, or model-controlled content. It grants no
/// authority and is not an authorization denial from the future policy engine.
public struct ToolRegistryError: Sendable, Hashable, Error {
    /// The stable machine-readable failure reason.
    public let reason: ToolRegistryFailureReason

    /// A safe field category, when one improves diagnostics.
    public let field: ToolRegistryField?

    /// The applicable public resource bound, when the failure exceeded one.
    public let limit: Int?
}

/// Deterministic resource limits enforced by the Phase 2 Tool Registry.
///
/// The constants are public for host-side preflight and tests. The registry
/// remains authoritative for enforcement and never truncates values to fit.
public enum ToolRegistryLimits: Sendable {
    /// Maximum UTF-8 byte count of a valid `ToolID`.
    public static let maximumToolIDLength = 128

    /// Maximum number of dot-separated `ToolID` segments.
    public static let maximumToolIDSegments = 8

    /// Maximum UTF-8 byte count of one `ToolID` segment.
    public static let maximumToolIDSegmentLength = 32

    /// Maximum canonical decimal length of a tool or snapshot version.
    public static let maximumVersionLength = 20

    /// Maximum UTF-8 byte count of definition and snapshot identifiers.
    public static let maximumOpaqueIdentifierLength = 64

    /// Maximum definitions in one immutable snapshot.
    public static let maximumDefinitionsPerSnapshot = 1_024

    /// Maximum distinct capability declarations on one definition.
    public static let maximumCapabilitiesPerDefinition = 16

    /// Maximum printable ASCII byte count of a display title.
    public static let maximumDisplayTitleLength = 80

    /// Maximum printable ASCII byte count of a safe summary.
    public static let maximumSafeSummaryLength = 240

    /// Maximum byte count of a documentation reference identifier.
    public static let maximumDocumentationReferenceLength = 64
}

extension ToolRegistryError {
    static func make(
        _ reason: ToolRegistryFailureReason,
        field: ToolRegistryField? = nil,
        limit: Int? = nil
    ) -> ToolRegistryError {
        ToolRegistryError(reason: reason, field: field, limit: limit)
    }
}
