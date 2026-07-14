import SecureToolKitCore
import XCTest

final class ToolRegistryConcurrencyTests: XCTestCase {
    func testRegistryPublicValuesCompileAsSendable() {
        requireSendable(ToolRegistrySnapshotID.self)
        requireSendable(ToolRegistrySnapshotVersion.self)
        requireSendable(ToolDefinitionReference.self)
        requireSendable(ToolLifecycleState.self)
        requireSendable(ToolMetadata.self)
        requireSendable(ToolRegistryError.self)
        requireSendable(ToolRegistryDraft.self)
        requireSendable(ToolRegistrySnapshot.self)
        requireSendable(ToolLookupResult.self)
    }

    func testConcurrentReadsOfOneSnapshotAreSafe() async throws {
        let definition = try makeDefinition()
        let snapshot = try makeInitialSnapshot(definitions: [definition])

        let identifiers = try await withThrowingTaskGroup(
            of: ToolDefinitionID.self,
            returning: [ToolDefinitionID].self
        ) { group in
            for _ in 0..<32 {
                group.addTask {
                    try snapshot.lookup(
                        toolID: definition.toolID,
                        version: definition.version
                    ).definition.id
                }
            }

            var values: [ToolDefinitionID] = []
            for try await identifier in group {
                values.append(identifier)
            }
            return values
        }

        XCTAssertEqual(identifiers.count, 32)
        XCTAssertTrue(identifiers.allSatisfy { $0 == definition.id })
    }

    private func requireSendable<Value: Sendable>(_: Value.Type) {}
}
