import SecureToolKitCore
import XCTest

final class HostAttestationTests: XCTestCase {
    func testHostAuthorityScopeBoundariesAreExactAndDeterministic() throws {
        let resources = (0..<Phase4Limits.maximumIntentResources).map {
            ResourceID(rawValue: "resource-\($0)")
        }
        let scope = try HostAuthorityScope(
            capabilities: [.resourceDelete, .dataRead, .financialTransfer],
            resources: Array(resources.reversed())
        )
        XCTAssertEqual(
            scope.capabilities,
            [.dataRead, .financialTransfer, .resourceDelete]
        )
        XCTAssertEqual(scope.resources, resources.sorted { $0.rawValue < $1.rawValue })

        assertPhase4Error(.invalidHostAuthority) {
            _ = try HostAuthorityScope(capabilities: [], resources: resources)
        }
        assertPhase4Error(.invalidHostAuthority) {
            _ = try HostAuthorityScope(
                capabilities: [.dataRead, .dataRead],
                resources: resources
            )
        }
        assertPhase4Error(.resourceLimitExceeded) {
            _ = try HostAuthorityScope(
                capabilities: [.dataRead],
                resources: resources + [ResourceID(rawValue: "resource-overflow")]
            )
        }
    }

    func testAuthorityRolesAreUniqueAndDeterministicallyOrdered() throws {
        let authority = try phase4Authority(roles: [
            .influenceCollector, .authenticationAuthority, .provenanceAuthority,
        ])
        XCTAssertEqual(
            authority.roles,
            [.authenticationAuthority, .provenanceAuthority, .influenceCollector]
        )
    }

    func testEmptyAuthorityRolesReject() {
        assertPhase4Error(.invalidHostAuthority) {
            _ = try phase4Authority(roles: [])
        }
    }

    func testDuplicateAuthorityRolesReject() {
        assertPhase4Error(.invalidHostAuthority) {
            _ = try phase4Authority(roles: [
                .authenticationAuthority, .authenticationAuthority,
            ])
        }
    }

    func testCorrectRoleAndFactValidate() throws {
        let claim = try phase4RawAttestation(
            id: "context-proof",
            role: .authenticationAuthority,
            fact: .securityContext(phase4ContextBinding())
        )
        let result = try HostAttestationValidator.validate(
            claim,
            authority: phase4Authority(),
            capabilityBoundary: phase4HostCapabilityBoundary,
            evaluationTime: phase4Time()
        )
        XCTAssertEqual(result.id.rawValue, "context-proof")
        XCTAssertEqual(result.role, .authenticationAuthority)
        assertPhase4Error(.invalidHostAuthority) {
            _ = try HostAttestationValidator.validate(
                claim,
                authority: phase4Authority(),
                capabilityBoundary: HostCapabilityBoundary(),
                evaluationTime: phase4Time()
            )
        }
    }

    func testWrongFactRoleRejects() throws {
        let claim = try phase4RawAttestation(
            id: "wrong-role",
            role: .influenceCollector,
            fact: .securityContext(phase4ContextBinding())
        )
        assertPhase4Error(.attestationRoleMismatch) {
            _ = try HostAttestationValidator.validate(
                claim,
                authority: phase4Authority(),
                capabilityBoundary: phase4HostCapabilityBoundary,
                evaluationTime: phase4Time()
            )
        }
    }

    func testRoleAbsentFromAuthorityRejects() throws {
        let claim = try phase4RawAttestation(
            id: "intent-proof",
            role: .intentCaptureAuthority,
            fact: .userIntent(phase4IntentBinding())
        )
        assertPhase4Error(.attestationRoleMismatch) {
            _ = try HostAttestationValidator.validate(
                claim,
                authority: phase4Authority(roles: [.authenticationAuthority]),
                capabilityBoundary: phase4HostCapabilityBoundary,
                evaluationTime: phase4Time()
            )
        }
    }

    func testIssuerMismatchRejects() throws {
        let claim = try phase4RawAttestation(
            id: "wrong-issuer",
            role: .authenticationAuthority,
            fact: .securityContext(phase4ContextBinding()),
            issuer: "other-authority"
        )
        assertPhase4Error(.attestationIssuerMismatch) {
            _ = try HostAttestationValidator.validate(
                claim,
                authority: phase4Authority(),
                capabilityBoundary: phase4HostCapabilityBoundary,
                evaluationTime: phase4Time()
            )
        }
    }

    func testNotBeforeBoundaryIsInclusive() throws {
        let claim = try phase4RawAttestation(
            id: "boundary-proof",
            role: .authenticationAuthority,
            fact: .securityContext(phase4ContextBinding()),
            validity: phase4Validity(issuedAt: 90, notBefore: 100, expiresAt: 110)
        )
        XCTAssertNoThrow(
            try HostAttestationValidator.validate(
                claim,
                authority: phase4Authority(),
                capabilityBoundary: phase4HostCapabilityBoundary,
                evaluationTime: phase4Time(100)
            )
        )
    }

    func testExpiryBoundaryIsExclusive() throws {
        let claim = try phase4RawAttestation(
            id: "expired-proof",
            role: .authenticationAuthority,
            fact: .securityContext(phase4ContextBinding()),
            validity: phase4Validity(issuedAt: 90, notBefore: 90, expiresAt: 100)
        )
        assertPhase4Error(.expired) {
            _ = try HostAttestationValidator.validate(
                claim,
                authority: phase4Authority(),
                capabilityBoundary: phase4HostCapabilityBoundary,
                evaluationTime: phase4Time(100)
            )
        }
    }

    func testBeforeNotBeforeRejects() throws {
        let claim = try phase4RawAttestation(
            id: "future-proof",
            role: .authenticationAuthority,
            fact: .securityContext(phase4ContextBinding()),
            validity: phase4Validity(issuedAt: 90, notBefore: 100, expiresAt: 110)
        )
        assertPhase4Error(.notYetValid) {
            _ = try HostAttestationValidator.validate(
                claim,
                authority: phase4Authority(),
                capabilityBoundary: phase4HostCapabilityBoundary,
                evaluationTime: phase4Time(99)
            )
        }
    }

    func testDuplicateAttestationIDsReject() throws {
        let claim = try phase4RawAttestation(
            id: "duplicate-proof",
            role: .authenticationAuthority,
            fact: .securityContext(phase4ContextBinding())
        )
        assertPhase4Error(.invalidAttestation) {
            _ = try HostAttestationValidator.validate(
                [claim, claim],
                authority: phase4Authority(),
                capabilityBoundary: phase4HostCapabilityBoundary,
                evaluationTime: phase4Time()
            )
        }
    }

    func testAttestationsSortByExactIdentifier() throws {
        let first = try phase4RawAttestation(
            id: "attestation-zulu",
            role: .authenticationAuthority,
            fact: .securityContext(phase4ContextBinding(id: "context-zulu"))
        )
        let second = try phase4RawAttestation(
            id: "attestation-alpha",
            role: .intentCaptureAuthority,
            fact: .userIntent(phase4IntentBinding(id: "intent-alpha"))
        )
        let result = try HostAttestationValidator.validate(
            [first, second],
            authority: phase4Authority(),
            capabilityBoundary: phase4HostCapabilityBoundary,
            evaluationTime: phase4Time()
        )
        XCTAssertEqual(result.map(\.id.rawValue), ["attestation-alpha", "attestation-zulu"])
    }

    func testPhase4IdentifierAndTimeBoundariesRejectWithoutRepair() throws {
        let exact = String(repeating: "a", count: Phase4Limits.maximumIdentifierLength)
        XCTAssertEqual(try ContextID(validating: exact).rawValue, exact)
        assertPhase4Error(.invalidIdentifier) {
            _ = try ContextID(validating: exact + "a")
        }
        assertPhase4Error(.resourceLimitExceeded) {
            _ = try EpochSeconds(Phase4Limits.maximumEpochSecond + 1)
        }
    }

    func testMalformedValidityWindowRejects() throws {
        assertPhase4Error(.invalidValidityWindow) {
            _ = try ValidityWindow(
                issuedAt: phase4Time(100),
                notBefore: phase4Time(99),
                expiresAt: phase4Time(110)
            )
        }
        assertPhase4Error(.invalidValidityWindow) {
            _ = try ValidityWindow(
                issuedAt: phase4Time(90),
                notBefore: phase4Time(100),
                expiresAt: phase4Time(100)
            )
        }
    }
}
