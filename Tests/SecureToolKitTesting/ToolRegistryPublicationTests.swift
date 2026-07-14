import SecureToolKitCore
import XCTest

final class ToolRegistryPublicationTests: XCTestCase {
    func testDuplicateExactToolAndVersionRejectsCompletePublication() throws {
        let first = try makeDefinition(id: "definition-one")
        let second = try makeDefinition(id: "definition-two")
        var draft = ToolRegistryDraft()
        try draft.add(first)
        try draft.add(second)

        var published: ToolRegistrySnapshot?
        do {
            published = try draft.publishInitial(
                snapshotID: ToolRegistrySnapshotID(validating: "primary-registry"),
                version: ToolRegistrySnapshotVersion(generation: 1)
            )
            XCTFail("Expected duplicate identity rejection")
        } catch let error as ToolRegistryError {
            XCTAssertEqual(error.reason, .duplicateToolIdentity)
        }

        XCTAssertNil(published)
        XCTAssertEqual(draft.count, 2)
    }

    func testReusedDefinitionIDRejectsCompletePublication() throws {
        let first = try makeDefinition(id: "shared-definition")
        let second = try makeDefinition(
            id: "shared-definition",
            toolID: "calendar.create-draft",
            title: "Create Draft"
        )
        var draft = ToolRegistryDraft()
        try draft.add(first)
        try draft.add(second)

        assertToolRegistryError(.duplicateDefinitionID) {
            _ = try draft.publishInitial(
                snapshotID: ToolRegistrySnapshotID(validating: "primary-registry"),
                version: ToolRegistrySnapshotVersion(generation: 1)
            )
        }
    }

    func testLifecycleVariantsStillCollideOnExactIdentity() throws {
        let active = try makeDefinition(id: "definition-active", lifecycle: .active)
        let deprecated = try makeDefinition(
            id: "definition-deprecated",
            lifecycle: .deprecated
        )
        var draft = ToolRegistryDraft()
        try draft.add(active)
        try draft.add(deprecated)

        assertToolRegistryError(.duplicateToolIdentity) {
            _ = try draft.publishInitial(
                snapshotID: ToolRegistrySnapshotID(validating: "primary-registry"),
                version: ToolRegistrySnapshotVersion(generation: 1)
            )
        }
    }

    func testInitialPublicationRequiresVersionOneAndActiveDefinitions() throws {
        let definition = try makeDefinition()
        var draft = ToolRegistryDraft()
        try draft.add(definition)

        assertToolRegistryError(.invalidSnapshotVersion) {
            _ = try draft.publishInitial(
                snapshotID: ToolRegistrySnapshotID(validating: "primary-registry"),
                version: ToolRegistrySnapshotVersion(generation: 2)
            )
        }

        var deprecatedDraft = ToolRegistryDraft()
        try deprecatedDraft.add(try makeDefinition(lifecycle: .deprecated))
        assertToolRegistryError(.invalidLifecycleTransition) {
            _ = try deprecatedDraft.publishInitial(
                snapshotID: ToolRegistrySnapshotID(validating: "primary-registry"),
                version: ToolRegistrySnapshotVersion(generation: 1)
            )
        }
    }

    func testEmptyRegistryPublishesAndFailsClosedOnLookup() throws {
        let draft = ToolRegistryDraft()
        let snapshot = try draft.publishInitial(
            snapshotID: ToolRegistrySnapshotID(validating: "empty-registry"),
            version: ToolRegistrySnapshotVersion(generation: 1)
        )

        XCTAssertEqual(snapshot.count, 0)
        XCTAssertEqual(snapshot.definitions, [])
        assertToolRegistryError(.unknownTool) {
            _ = try snapshot.lookup(
                toolID: ToolID(validating: "payments.submit"),
                version: ToolVersion(generation: 1)
            )
        }
    }

    func testDefinitionLimitIsDeterministicAndDoesNotMutateOnFailure() throws {
        var draft = ToolRegistryDraft()
        for index in 0..<ToolRegistryLimits.maximumDefinitionsPerSnapshot {
            try draft.add(
                makeDefinition(
                    id: "definition-\(index)",
                    toolID: "generated.tool-\(index)",
                    title: "Generated Tool \(index)"
                )
            )
        }

        let countBeforeFailure = draft.count
        assertToolRegistryError(.registryLimitExceeded) {
            try draft.add(
                makeDefinition(
                    id: "definition-over-limit",
                    toolID: "generated.over-limit",
                    title: "Over Limit"
                )
            )
        }
        XCTAssertEqual(draft.count, countBeforeFailure)
    }

    func testEquivalentInputPublishesEqualSnapshots() throws {
        let definitions = [
            try makeDefinition(),
            try makeDefinition(
                id: "calendar-create-1",
                toolID: "calendar.create-draft",
                capabilities: [.dataWrite],
                title: "Create Draft"
            ),
        ]

        let first = try makeInitialSnapshot(definitions: definitions)
        let second = try makeInitialSnapshot(definitions: definitions)

        XCTAssertEqual(first, second)
    }

    func testInsertionOrderDoesNotAffectSnapshotOrder() throws {
        let definitions = [
            try makeDefinition(
                id: "projects-read-2",
                toolID: "projects.read-status",
                version: 2,
                capabilities: [.dataRead],
                title: "Read Status V2"
            ),
            try makeDefinition(),
            try makeDefinition(
                id: "projects-read-1",
                toolID: "projects.read-status",
                version: 1,
                capabilities: [.dataRead],
                title: "Read Status V1"
            ),
        ]

        let permutations = [
            [0, 1, 2], [0, 2, 1], [1, 0, 2],
            [1, 2, 0], [2, 0, 1], [2, 1, 0],
        ]
        let expected = try makeInitialSnapshot(definitions: definitions).definitions

        for permutation in permutations {
            let permuted = permutation.map { definitions[$0] }
            let snapshot = try makeInitialSnapshot(definitions: permuted)
            XCTAssertEqual(snapshot.definitions, expected)
        }

        XCTAssertEqual(
            expected.map { "\($0.toolID.rawValue)@\($0.version.rawValue)" },
            ["payments.submit@1", "projects.read-status@1", "projects.read-status@2"]
        )
    }
}
