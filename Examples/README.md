# Examples

Phase 1 supports value construction and untrusted proposal representation only:

```swift
import SecureToolKitCore

struct SearchArguments: Sendable, Hashable {
    let resource: String
}

let proposal = ToolProposal(
    id: ProposalID(rawValue: "proposal-1"),
    toolID: ToolID(rawValue: "documents.search"),
    toolVersion: ToolVersion(rawValue: "1"),
    arguments: SearchArguments(resource: "handbook"),
    provenance: Provenance(source: .model, trustClass: .untrusted),
    influences: []
)
```

This example performs no validation, policy evaluation, authorization, confirmation, or execution. A host execution example is deferred to Phase 9 and must remain outside SecureToolKit.
