import SecureToolKitCore
import XCTest

final class ToolMetadataCapabilityTests: XCTestCase {
    func testCapabilityDeclarationsAreSortedMaximumClassificationsOnly() throws {
        let definition = try makeDefinition(
            capabilities: [.resourceDelete, .dataRead, .communicationExternal]
        )

        XCTAssertEqual(
            definition.maximumCapabilities.map(\.id.rawValue),
            ["communication.external", "data.read", "resource.delete"]
        )
        XCTAssertEqual(definition.lifecycle, .active)
    }

    func testEmptyCapabilitySetFailsClosed() {
        assertToolRegistryError(.emptyCapabilitySet) {
            _ = try makeDefinition(capabilities: [])
        }
    }

    func testDuplicateCapabilityFailsClosed() {
        assertToolRegistryError(.duplicateCapability) {
            _ = try makeDefinition(capabilities: [.dataRead, .dataRead])
        }
    }

    func testCapabilityLimitIsEnforcedBeforePublication() {
        let excessive = Array(
            repeating: CapabilityID.dataRead,
            count: ToolRegistryLimits.maximumCapabilitiesPerDefinition + 1
        )
        assertToolRegistryError(.registryLimitExceeded) {
            _ = try makeDefinition(capabilities: excessive)
        }
    }

    func testMetadataCategoriesRemainDistinctAndNonAuthoritative() throws {
        let documentation = try DocumentationReferenceID(validating: "docs.payments-submit")
        let metadata = ToolMetadata(
            security: ToolSecurityMetadata(
                risk: .critical,
                sideEffect: .financial,
                reversibility: .irreversible
            ),
            display: try ToolDisplayMetadata(
                title: "Submit Payment",
                safeSummary: "Submits one payment after later authorization"
            ),
            descriptive: ToolDescriptiveMetadata(
                documentationReferenceID: documentation
            )
        )

        XCTAssertEqual(metadata.security.risk, .critical)
        XCTAssertEqual(metadata.display.title, "Submit Payment")
        XCTAssertEqual(metadata.descriptive.documentationReferenceID, documentation)
    }

    func testDisplayMetadataRejectsControlsUnicodeWhitespaceAndOversizeText() {
        let tooLong = String(
            repeating: "a",
            count: ToolRegistryLimits.maximumDisplayTitleLength + 1
        )
        let invalid = [
            "", " Leading", "Trailing ", "Line\nBreak", "BiDi\u{202E}", "Café", tooLong,
        ]
        for title in invalid {
            assertToolRegistryError(.metadataViolation) {
                _ = try ToolDisplayMetadata(title: title, safeSummary: "Safe summary")
            }
        }

        let oversizedSummary = String(
            repeating: "s",
            count: ToolRegistryLimits.maximumSafeSummaryLength + 1
        )
        assertToolRegistryError(.metadataViolation) {
            _ = try ToolDisplayMetadata(title: "Safe Title", safeSummary: oversizedSummary)
        }
    }

    func testDocumentationReferenceIsNotAURLAndRejectsUnsafeText() {
        for reference in ["", "https://example.com", "Docs.Entry", " docs.entry", "docs_entry"] {
            assertToolRegistryError(.metadataViolation) {
                _ = try DocumentationReferenceID(validating: reference)
            }
        }
    }
}
