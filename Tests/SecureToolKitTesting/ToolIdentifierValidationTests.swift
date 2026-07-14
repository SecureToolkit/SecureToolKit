import SecureToolKitCore
import XCTest

final class ToolIdentifierValidationTests: XCTestCase {
    func testValidToolIDExamplesAreAcceptedExactly() throws {
        let values = [
            "payments.submit",
            "calendar.create-draft",
            "projects.read-status",
            "a.b",
            "a1.b2-c3",
        ]

        for value in values {
            XCTAssertEqual(try ToolID(validating: value).rawValue, value)
        }
    }

    func testInvalidToolIDClassesAreRejectedWithoutRepair() {
        let oversizedSegment = String(repeating: "a", count: 33)
        let tooManySegments = Array(repeating: "a", count: 9).joined(separator: ".")
        let oversizedIdentifier = Array(repeating: "a234567890123456", count: 8)
            .joined(separator: ".")
        let invalid = [
            "",
            "single",
            "Payments.submit",
            "payments.Submit",
            " payments.submit",
            "payments.submit ",
            "payments submit.now",
            "payments..submit",
            ".payments.submit",
            "payments.submit.",
            "payments.-submit",
            "payments.submit-",
            "payments._submit",
            "payments/submit.now",
            "pаyments.submit",
            "payments.submıt",
            "payments.提交",
            "payments.\t.submit",
            "\(oversizedSegment).submit",
            tooManySegments,
            oversizedIdentifier,
        ]

        for value in invalid {
            assertToolRegistryError(.invalidToolID) {
                _ = try ToolID(validating: value)
            }
        }
    }

    func testGeneratedASCIIControlsAreRejectedDeterministically() {
        let invalidScalars = Array(0...31) + [127]
        for value in invalidScalars {
            let scalar = UnicodeScalar(value)!
            assertToolRegistryError(.invalidToolID) {
                _ = try ToolID(validating: "pay\(String(scalar))ments.submit")
            }
        }
    }

    func testToolIDLengthAndSegmentBoundariesAreExact() throws {
        let segment32 = String(repeating: "a", count: 32)
        let segment29 = String(repeating: "b", count: 29)
        let valid128 = [segment32, segment32, segment32, segment29].joined(separator: ".")
        let invalid129 = valid128 + "b"

        XCTAssertEqual(valid128.utf8.count, ToolRegistryLimits.maximumToolIDLength)
        XCTAssertEqual(try ToolID(validating: valid128).rawValue, valid128)
        assertToolRegistryError(.invalidToolID) {
            _ = try ToolID(validating: invalid129)
        }
    }

    func testValidToolVersionsAreCanonicalPositiveGenerations() throws {
        let maximum = String(UInt64.max)

        XCTAssertEqual(try ToolVersion(validating: "1").generation, 1)
        XCTAssertEqual(try ToolVersion(validating: "42").rawValue, "42")
        XCTAssertEqual(try ToolVersion(validating: maximum).rawValue, maximum)
        XCTAssertLessThan(
            try ToolVersion(generation: 1),
            try ToolVersion(generation: 2)
        )
    }

    func testInvalidAndAmbiguousToolVersionsAreRejected() {
        let invalid = [
            "", "0", "00", "01", "+1", "-1", "1.0", "1.2.3", "v1", " 1", "1 ",
            "18446744073709551616",
        ]

        for value in invalid {
            assertToolRegistryError(.invalidToolVersion) {
                _ = try ToolVersion(validating: value)
            }
        }
        assertToolRegistryError(.invalidToolVersion) {
            _ = try ToolVersion(generation: 0)
        }
    }

    func testDefinitionAndSnapshotIdentifiersRejectUnsafeSyntax() throws {
        XCTAssertEqual(
            try ToolDefinitionID(validating: "payments-submit-1").rawValue,
            "payments-submit-1"
        )
        XCTAssertEqual(
            try ToolRegistrySnapshotID(validating: "primary-registry").rawValue,
            "primary-registry"
        )

        let invalid = [
            "", "UPPER", " leading", "trailing ", "-leading", "trailing-", "has.dot",
            "unicodé",
        ]
        for value in invalid {
            assertToolRegistryError(.invalidDefinitionID) {
                _ = try ToolDefinitionID(validating: value)
            }
            assertToolRegistryError(.invalidSnapshotID) {
                _ = try ToolRegistrySnapshotID(validating: value)
            }
        }

        assertToolRegistryError(.invalidSnapshotVersion) {
            _ = try ToolRegistrySnapshotVersion(validating: "01")
        }
        assertToolRegistryError(.invalidSnapshotVersion) {
            _ = try ToolRegistrySnapshotVersion(generation: 0)
        }
    }

    func testUnknownCapabilityIdentifierFailsClosed() throws {
        XCTAssertEqual(try CapabilityID(validating: "data.read"), .dataRead)
        assertToolRegistryError(.invalidCapability) {
            _ = try CapabilityID(validating: "data.admin")
        }
    }
}

func assertToolRegistryError(
    _ expected: ToolRegistryFailureReason,
    file: StaticString = #filePath,
    line: UInt = #line,
    _ operation: () throws -> Void
) {
    XCTAssertThrowsError(try operation(), file: file, line: line) { error in
        guard let registryError = error as? ToolRegistryError else {
            return XCTFail("Expected ToolRegistryError", file: file, line: line)
        }
        XCTAssertEqual(registryError.reason, expected, file: file, line: line)
    }
}
