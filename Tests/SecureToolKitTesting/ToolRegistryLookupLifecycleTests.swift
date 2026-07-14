import SecureToolKitCore
import XCTest

final class ToolRegistryLookupLifecycleTests: XCTestCase {
    func testExactVersionLookupNeverFallsBack() throws {
        let versionOne = try makeDefinition()
        let versionTwo = try makeDefinition(
            id: "payments-submit-2",
            version: 2,
            title: "Submit Payment V2"
        )
        let snapshot = try makeInitialSnapshot(definitions: [versionTwo, versionOne])

        let exact = try snapshot.lookup(
            toolID: ToolID(validating: "payments.submit"),
            version: ToolVersion(generation: 1)
        )
        XCTAssertEqual(exact.definition.id, versionOne.id)

        assertToolRegistryError(.unknownToolVersion) {
            _ = try snapshot.lookup(
                toolID: ToolID(validating: "payments.submit"),
                version: ToolVersion(generation: 3)
            )
        }
    }

    func testUnknownToolAndUnknownVersionAreDistinct() throws {
        let snapshot = try makeInitialSnapshot(definitions: [makeDefinition()])

        assertToolRegistryError(.unknownTool) {
            _ = try snapshot.lookup(
                toolID: ToolID(validating: "calendar.create-draft"),
                version: ToolVersion(generation: 1)
            )
        }
        assertToolRegistryError(.unknownToolVersion) {
            _ = try snapshot.lookup(
                toolID: ToolID(validating: "payments.submit"),
                version: ToolVersion(generation: 2)
            )
        }
    }

    func testDeprecatedDefinitionRemainsExactlyResolvable() throws {
        let active = try makeDefinition()
        let first = try makeInitialSnapshot(definitions: [active])
        let deprecated = try makeDefinition(lifecycle: .deprecated)
        let second = try makeSuccessorSnapshot(definitions: [deprecated], replacing: first)

        let result = try second.lookup(
            toolID: deprecated.toolID,
            version: deprecated.version
        )

        XCTAssertEqual(result.definition.lifecycle, .deprecated)
        XCTAssertEqual(result.reference.snapshotVersion, second.version)
    }

    func testRetiredDefinitionRejectsOrdinaryLookupButAllowsHistoricalInspection() throws {
        let active = try makeDefinition()
        let first = try makeInitialSnapshot(definitions: [active])
        let retired = try makeDefinition(lifecycle: .retired)
        let second = try makeSuccessorSnapshot(definitions: [retired], replacing: first)

        assertToolRegistryError(.retiredDefinition) {
            _ = try second.lookup(toolID: retired.toolID, version: retired.version)
        }
        XCTAssertEqual(try second.inspectDefinition(id: retired.id).lifecycle, .retired)

        let oldResult = try first.lookup(toolID: active.toolID, version: active.version)
        XCTAssertEqual(oldResult.definition.lifecycle, .active)
    }

    func testOldSnapshotRemainsUnchangedAfterSuccessorPublication() throws {
        let active = try makeDefinition()
        let first = try makeInitialSnapshot(definitions: [active])
        let originalDefinitions = first.definitions
        let deprecated = try makeDefinition(lifecycle: .deprecated)

        _ = try makeSuccessorSnapshot(definitions: [deprecated], replacing: first)

        XCTAssertEqual(first.definitions, originalDefinitions)
        XCTAssertEqual(first.definitions.first?.lifecycle, .active)
    }

    func testSuccessorCannotRemoveOrMutateExistingRegistration() throws {
        let active = try makeDefinition()
        let first = try makeInitialSnapshot(definitions: [active])

        assertToolRegistryError(.invalidLifecycleTransition) {
            _ = try makeSuccessorSnapshot(definitions: [], replacing: first)
        }

        let changedMetadata = try makeDefinition(
            lifecycle: .active,
            title: "Changed Same Version"
        )
        assertToolRegistryError(.definitionReferenceMismatch) {
            _ = try makeSuccessorSnapshot(
                definitions: [changedMetadata],
                replacing: first
            )
        }
    }

    func testLifecycleCannotReactivateAfterRetirement() throws {
        let active = try makeDefinition()
        let first = try makeInitialSnapshot(definitions: [active])
        let retired = try makeDefinition(lifecycle: .retired)
        let second = try makeSuccessorSnapshot(definitions: [retired], replacing: first)
        let reactivated = try makeDefinition(lifecycle: .active)

        assertToolRegistryError(.invalidLifecycleTransition) {
            _ = try makeSuccessorSnapshot(definitions: [reactivated], replacing: second)
        }
    }

    func testNewDefinitionInSuccessorMustBeginActive() throws {
        let firstDefinition = try makeDefinition()
        let first = try makeInitialSnapshot(definitions: [firstDefinition])
        let newDeprecated = try makeDefinition(
            id: "calendar-create-1",
            toolID: "calendar.create-draft",
            lifecycle: .deprecated,
            capabilities: [.dataWrite],
            title: "Create Draft"
        )

        assertToolRegistryError(.invalidLifecycleTransition) {
            _ = try makeSuccessorSnapshot(
                definitions: [firstDefinition, newDeprecated],
                replacing: first
            )
        }
    }

    func testSuccessorRequiresSameSnapshotAndExactNextVersion() throws {
        let definition = try makeDefinition()
        let first = try makeInitialSnapshot(definitions: [definition])
        var draft = ToolRegistryDraft()
        try draft.add(definition)

        assertToolRegistryError(.staleSnapshot) {
            _ = try draft.publishSuccessor(
                snapshotID: ToolRegistrySnapshotID(validating: "another-registry"),
                version: ToolRegistrySnapshotVersion(generation: 2),
                replacing: first
            )
        }
        assertToolRegistryError(.staleSnapshot) {
            _ = try draft.publishSuccessor(
                snapshotID: first.id,
                version: ToolRegistrySnapshotVersion(generation: 3),
                replacing: first
            )
        }
    }

    func testSnapshotBoundReferencesRejectStaleAndMismatchedUse() throws {
        let definition = try makeDefinition()
        let first = try makeInitialSnapshot(definitions: [definition])
        let result = try first.lookup(toolID: definition.toolID, version: definition.version)
        let second = try makeSuccessorSnapshot(definitions: [definition], replacing: first)

        assertToolRegistryError(.staleSnapshot) {
            _ = try second.lookup(reference: result.reference)
        }

        let mismatchedDefinition = try makeDefinition(id: "another-definition")
        let mismatched = ToolDefinitionReference(
            snapshotID: first.id,
            snapshotVersion: first.version,
            definition: mismatchedDefinition
        )
        assertToolRegistryError(.definitionReferenceMismatch) {
            _ = try first.lookup(reference: mismatched)
        }

        assertToolRegistryError(.unknownDefinition) {
            _ = try first.inspectDefinition(
                id: ToolDefinitionID(validating: "unknown-definition")
            )
        }
    }

    func testReferenceRejectsConflictingReuseOfSnapshotIdentity() throws {
        let original = try makeDefinition()
        let first = try makeInitialSnapshot(definitions: [original])
        let reference = try first.lookup(
            toolID: original.toolID,
            version: original.version
        ).reference

        let conflicting = try makeDefinition(title: "Conflicting Registration")
        let conflictingSnapshot = try makeInitialSnapshot(definitions: [conflicting])

        XCTAssertEqual(conflictingSnapshot.id, first.id)
        XCTAssertEqual(conflictingSnapshot.version, first.version)
        assertToolRegistryError(.definitionReferenceMismatch) {
            _ = try conflictingSnapshot.lookup(reference: reference)
        }
    }
}
