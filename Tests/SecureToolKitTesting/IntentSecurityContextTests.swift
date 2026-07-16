import SecureToolKitCore
import XCTest

final class IntentSecurityContextTests: XCTestCase {
    func testClosedPhase4VersionsRejectUnknownGenerations() throws {
        XCTAssertEqual(try IntentVersion(validating: 1), .v1)
        XCTAssertEqual(try SecurityContextVersion(validating: 1), .v1)
        XCTAssertEqual(try EvaluationInputVersion(validating: 1), .v1)
        assertPhase4Error(.unsupportedVersion) { _ = try IntentVersion(validating: 2) }
        assertPhase4Error(.unsupportedVersion) {
            _ = try SecurityContextVersion(validating: 0)
        }
        assertPhase4Error(.unsupportedVersion) {
            _ = try EvaluationInputVersion(validating: 9)
        }
    }

    func testValidHostAttestedSecurityContextConstruction() throws {
        let context = try phase4SecurityContext()
        XCTAssertEqual(context.id.rawValue, "context-1")
        XCTAssertEqual(context.subjectID, phase4Subject)
        XCTAssertEqual(context.tenantID, phase4Tenant)
        XCTAssertEqual(context.sessionBinding, .session(phase4Session))
        XCTAssertEqual(context.assurance, .multiFactor)
    }

    func testAuthenticationMethodsAreUniqueAndDeterministicallyOrdered() throws {
        let context = try phase4SecurityContext(methods: [
            .hardwareAuthenticator, .unknown, .knowledgeFactor,
        ])
        XCTAssertEqual(
            context.authenticationMethods,
            [.unknown, .knowledgeFactor, .hardwareAuthenticator]
        )
    }

    func testDuplicateAuthenticationMethodRejects() {
        assertPhase4Error(.invalidSecurityContext) {
            _ = try phase4SecurityContext(methods: [.knowledgeFactor, .knowledgeFactor])
        }
    }

    func testAuthenticationMethodLimitRejects() {
        assertPhase4Error(.resourceLimitExceeded) {
            _ = try phase4SecurityContext(
                methods: Array(
                    repeating: .knowledgeFactor,
                    count: Phase4Limits.maximumAuthenticationMethods + 1
                )
            )
        }
    }

    func testUnknownAssuranceRemainsExplicit() throws {
        let context = try phase4SecurityContext(assurance: .unknown)
        XCTAssertEqual(context.assurance, .unknown)
        XCTAssertNotEqual(context.assurance, .multiFactor)
    }

    func testStaleSecurityContextRejects() throws {
        let validity = try phase4Validity(issuedAt: 80, notBefore: 80, expiresAt: 99)
        let attestations = try phase4ValidatedAttestations(
            validity: validity,
            evaluationTime: phase4Time(98)
        )
        assertPhase4Error(.expired) {
            _ = try phase4SecurityContext(
                validity: validity,
                attestations: attestations,
                evaluationTime: phase4Time(100)
            )
        }
    }

    func testContextAttestationFactMismatchRejects() throws {
        let attestations = try phase4ValidatedAttestations()
        let claim = try SecurityContextClaim(
            id: ContextID(validating: "context-1"),
            version: .v1,
            subjectID: phase4Subject,
            tenantID: phase4Tenant,
            sessionBinding: .session(phase4Session),
            assurance: .singleFactor,
            authenticationMethods: [.knowledgeFactor],
            delegationID: nil,
            validity: phase4Validity(),
            authenticationAttestationID: HostAttestationID(
                validating: "attestation-context"
            )
        )
        assertPhase4Error(.attestationFactMismatch) {
            _ = try SecurityContextValidator.validate(
                claim,
                attestations: attestations,
                evaluationTime: phase4Time()
            )
        }
    }

    func testContextSubjectAndTenantAreAttestationBound() throws {
        let attestations = try phase4ValidatedAttestations()
        for (subject, tenant) in [
            (SubjectID(rawValue: "subject-2"), phase4Tenant),
            (phase4Subject, TenantID(rawValue: "tenant-2")),
        ] {
            let claim = try SecurityContextClaim(
                id: ContextID(validating: "context-1"),
                version: .v1,
                subjectID: subject,
                tenantID: tenant,
                sessionBinding: .session(phase4Session),
                assurance: .multiFactor,
                authenticationMethods: [.possessionFactor, .knowledgeFactor],
                delegationID: nil,
                validity: phase4Validity(),
                authenticationAttestationID: HostAttestationID(
                    validating: "attestation-context"
                )
            )
            assertPhase4Error(.attestationScopeMismatch) {
                _ = try SecurityContextValidator.validate(
                    claim,
                    attestations: attestations,
                    evaluationTime: phase4Time()
                )
            }
        }
    }

    func testDelegationRequiresMatchingEvidence() throws {
        let delegationID = try DelegationID(validating: "delegation-1")
        let context = try phase4SecurityContext(delegationID: delegationID)
        XCTAssertEqual(context.delegationID, delegationID)
        XCTAssertEqual(context.delegationAttestation?.role, .delegationAuthority)
    }

    func testDelegationMismatchRejects() throws {
        let delegationID = try DelegationID(validating: "delegation-1")
        let attestations = try phase4ValidatedAttestations(
            contextBinding: phase4ContextBinding(delegationID: delegationID),
            includeDelegation: false
        )
        assertPhase4Error(.delegationMismatch) {
            _ = try phase4SecurityContext(
                delegationID: delegationID,
                attestations: attestations
            )
        }
    }

    func testExactRequestIntentConstruction() throws {
        let lookup = try makePhase3Lookup()
        let request = try makeCanonicalPhase3Request()
        let intent = try phase4Intent(target: .exactRequest(request), lookup: lookup)
        XCTAssertEqual(intent.scope.target, .exactRequest(request))
        XCTAssertEqual(intent.scope.capabilityScope.capabilities, [.financialTransfer])
        XCTAssertEqual(intent.scope.resourceScope.resources.map(\.rawValue), ["invoice-1042"])

        let substitutedClaim = try UserIntentClaim(
            id: IntentID(rawValue: "intent-1"),
            version: .v1,
            subjectID: phase4Subject,
            tenantID: phase4Tenant,
            sessionBinding: .session(phase4Session),
            scope: IntentScope(
                target: .exactRequest(request),
                capabilityScope: IntentCapabilityScope(capabilities: [.financialTransfer]),
                resourceScope: IntentResourceScope(resources: [
                    ResourceID(rawValue: "invoice-substituted")
                ])
            ),
            validity: phase4Validity(),
            renewalGeneration: IntentRenewalGeneration(1),
            attestationID: HostAttestationID(validating: "attestation-intent")
        )
        assertPhase4Error(.attestationFactMismatch) {
            _ = try UserIntentValidator.validate(
                substitutedClaim,
                lookup: lookup,
                attestations: phase4ValidatedAttestations(),
                evaluationTime: phase4Time()
            )
        }
    }

    func testBoundedToolIntentConstruction() throws {
        let lookup = try makePhase3Lookup()
        let intent = try phase4Intent(
            target: .boundedTool(lookup.reference),
            lookup: lookup
        )
        XCTAssertEqual(intent.scope.target, .boundedTool(lookup.reference))
    }

    func testBoundedToolIdentityMismatchRejects() throws {
        let lookup = try makePhase3Lookup()
        let other = try makePhase3Lookup(version: 2)
        assertPhase4Error(.requestMismatch) {
            _ = try phase4Intent(
                target: .boundedTool(other.reference),
                lookup: lookup
            )
        }
    }

    func testIntentCapabilityExceedingDefinitionRejects() throws {
        let lookup = try makePhase3Lookup()
        assertPhase4Error(.capabilityScopeMismatch) {
            _ = try phase4Intent(
                target: .boundedTool(lookup.reference),
                lookup: lookup,
                capabilities: [.dataRead]
            )
        }
    }

    func testEmptyCapabilityRejectsAndEmptyResourceScopeIsExact() throws {
        assertPhase4Error(.invalidIntent) {
            _ = try IntentCapabilityScope(capabilities: [])
        }
        let resourceScope = try IntentResourceScope(resources: [])
        XCTAssertEqual(resourceScope.resources, [])
    }

    func testScopeCollectionsRejectDuplicatesAndSort() throws {
        assertPhase4Error(.invalidIntent) {
            _ = try IntentCapabilityScope(capabilities: [.dataRead, .dataRead])
        }
        assertPhase4Error(.invalidIntent) {
            _ = try IntentResourceScope(resources: [
                ResourceID(rawValue: "resource-1"),
                ResourceID(rawValue: "resource-1"),
            ])
        }
        let resources = try IntentResourceScope(resources: [
            ResourceID(rawValue: "resource-zulu"),
            ResourceID(rawValue: "resource-alpha"),
        ])
        XCTAssertEqual(
            resources.resources.map(\.rawValue),
            ["resource-alpha", "resource-zulu"]
        )
    }

    func testExpiredAndNotYetValidIntentReject() throws {
        let lookup = try makePhase3Lookup()
        for (validity, reason, time) in [
            (
                try phase4Validity(issuedAt: 80, notBefore: 80, expiresAt: 99),
                Phase4FailureReason.expired, try phase4Time(100)
            ),
            (
                try phase4Validity(issuedAt: 90, notBefore: 101, expiresAt: 110),
                Phase4FailureReason.notYetValid, try phase4Time(100)
            ),
        ] {
            assertPhase4Error(reason) {
                _ = try phase4Intent(
                    target: .boundedTool(lookup.reference),
                    lookup: lookup,
                    validity: validity,
                    evaluationTime: time
                )
            }
        }
    }

    func testIntentValidityBoundariesAreExact() throws {
        let lookup = try makePhase3Lookup()
        let validity = try phase4Validity(issuedAt: 90, notBefore: 100, expiresAt: 101)
        XCTAssertNoThrow(
            try phase4Intent(
                target: .boundedTool(lookup.reference),
                lookup: lookup,
                validity: validity,
                evaluationTime: phase4Time(100)
            )
        )
    }

    func testSessionIndependentIntentRequiresSessionIndependentEvidence() throws {
        let fixture = try Phase4Fixture(session: .sessionIndependent)
        XCTAssertEqual(fixture.intent.sessionBinding, .sessionIndependent)
        XCTAssertEqual(fixture.securityContext.sessionBinding, .sessionIndependent)
        XCTAssertNoThrow(try fixture.evaluationInput())
    }

    func testSessionBoundIntentRejectsMissingSessionEvidence() throws {
        let lookup = try makePhase3Lookup()
        let independentAttestations = try phase4ValidatedAttestations(
            scope: phase4Scope(session: .sessionIndependent),
            intentBinding: phase4IntentBinding(
                target: .boundedTool(lookup.reference)
            )
        )
        assertPhase4Error(.attestationScopeMismatch) {
            _ = try phase4Intent(
                target: .boundedTool(lookup.reference),
                lookup: lookup,
                session: .session(phase4Session),
                attestations: independentAttestations
            )
        }
    }

    func testUnsafeDisplaySummaryRejectsWithoutDefiningScope() throws {
        let lookup = try makePhase3Lookup()
        let attestations = try phase4ValidatedAttestations()
        let claim = try UserIntentClaim(
            id: IntentID(rawValue: "intent-1"),
            version: .v1,
            subjectID: phase4Subject,
            tenantID: phase4Tenant,
            sessionBinding: .session(phase4Session),
            scope: IntentScope(
                target: .boundedTool(lookup.reference),
                capabilityScope: IntentCapabilityScope(capabilities: [.financialTransfer]),
                resourceScope: IntentResourceScope(resources: [
                    ResourceID(rawValue: "invoice-1042")
                ])
            ),
            validity: phase4Validity(),
            renewalGeneration: IntentRenewalGeneration(1),
            attestationID: HostAttestationID(validating: "attestation-intent"),
            displaySummary: "unsafe\nsummary"
        )
        assertPhase4Error(.invalidIntent) {
            _ = try UserIntentValidator.validate(
                claim,
                lookup: lookup,
                attestations: attestations,
                evaluationTime: phase4Time()
            )
        }
    }

    func testRenewalGenerationMustBePositive() {
        assertPhase4Error(.invalidIntent) {
            _ = try IntentRenewalGeneration(0)
        }
    }

    func testPhase4ContextAndIntentValuesAreSendable() {
        requireSendable(SecurityContextClaim.self)
        requireSendable(SecurityContext.self)
        requireSendable(UserIntentClaim.self)
        requireSendable(UserIntentEnvelope.self)
        requireSendable(HostAttestationClaim.self)
        requireSendable(ValidatedHostAttestation.self)
    }

    private func requireSendable<Value: Sendable>(_: Value.Type) {}
}
