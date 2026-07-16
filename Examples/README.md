# Examples

The registry example below remains valid and demonstrates deterministic host-configured publication and exact lookup only. The complete Phase 6 structural issuance and validation pipeline is in [PHASE_6.md](PHASE_6.md).

```swift
import SecureToolKitCore

let toolID = try ToolID(validating: "documents.search")
let toolVersion = try ToolVersion(generation: 1)
let definitionID = try ToolDefinitionID(validating: "documents-search-1")
let metadata = ToolMetadata(
    security: ToolSecurityMetadata(
        risk: .moderate,
        sideEffect: .readOnly,
        reversibility: .notApplicable
    ),
    display: try ToolDisplayMetadata(
        title: "Search Documents",
        safeSummary: "Searches the configured document collection"
    ),
    descriptive: ToolDescriptiveMetadata(documentationReferenceID: nil)
)
let active = try ToolDefinition(
    id: definitionID,
    toolID: toolID,
    version: toolVersion,
    lifecycle: .active,
    schemaReference: SchemaReference(
        id: try SchemaID(validating: "projects-read-status"),
        version: .v1
    ),
    maximumCapabilities: [Capability(id: .dataRead)],
    metadata: metadata
)

var initialDraft = ToolRegistryDraft()
try initialDraft.add(active)
let first = try initialDraft.publishInitial(
    snapshotID: ToolRegistrySnapshotID(validating: "primary-registry"),
    version: ToolRegistrySnapshotVersion(generation: 1)
)

let resolved = try first.lookup(toolID: toolID, version: toolVersion)
// resolved is exact registry classification, never permission or authorization.

let retired = try ToolDefinition(
    id: definitionID,
    toolID: toolID,
    version: toolVersion,
    lifecycle: .retired,
    schemaReference: SchemaReference(
        id: try SchemaID(validating: "projects-read-status"),
        version: .v1
    ),
    maximumCapabilities: [Capability(id: .dataRead)],
    metadata: metadata
)
var successorDraft = ToolRegistryDraft()
try successorDraft.add(retired)
let second = try successorDraft.publishSuccessor(
    snapshotID: first.id,
    version: ToolRegistrySnapshotVersion(generation: 2),
    replacing: first
)

do {
    _ = try second.lookup(toolID: toolID, version: toolVersion)
} catch let error as ToolRegistryError where error.reason == .retiredDefinition {
    // Ordinary lookup fails closed. Historical inspection is separately explicit.
}
```

The example performs no argument validation, policy evaluation, authorization, confirmation, or execution. Registry publication must be protected by the host's authenticated administrative path. A host execution example remains deferred to Phase 9 and outside SecureToolKit.
