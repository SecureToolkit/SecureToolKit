import SecureToolKitCore
import XCTest

final class EvaluationInputTests: XCTestCase {
    func testHostAuthorityCapabilityCeilingRejectsRequestedBroadening() throws {
        let fixture = try Phase4Fixture(
            authorityScope: HostAuthorityScope(
                capabilities: [.dataRead],
                resources: [ResourceID(rawValue: "invoice-1042")]
            )
        )
        assertPhase4Error(.capabilityScopeMismatch) {
            _ = try fixture.evaluationInput()
        }
    }

    func testHostAuthorityResourceCeilingRejectsRequestedBroadening() throws {
        let fixture = try Phase4Fixture(
            authorityScope: HostAuthorityScope(
                capabilities: [.financialTransfer],
                resources: [ResourceID(rawValue: "invoice-other")]
            )
        )
        assertPhase4Error(.resourceScopeMismatch) {
            _ = try fixture.evaluationInput()
        }
    }

    func testRequestedResourceMustEqualArgumentDerivedResources() throws {
        let other = ResourceID(rawValue: "invoice-other")
        let fixture = try Phase4Fixture(
            authorityScope: HostAuthorityScope(
                capabilities: [.financialTransfer],
                resources: [ResourceID(rawValue: "invoice-1042"), other]
            ),
            intentResources: [ResourceID(rawValue: "invoice-1042"), other],
            requestedResources: [other]
        )
        assertPhase4Error(.resourceScopeMismatch) {
            _ = try fixture.evaluationInput()
        }
    }

    func testSameClaimsFromDifferentHostCapabilityBoundaryReject() throws {
        let original = try Phase4Fixture()
        let substituted = try Phase4Fixture(capabilityBoundary: HostCapabilityBoundary())
        assertPhase4Error(.invalidHostAuthority) {
            _ = try original.evaluationInput(securityContext: substituted.securityContext)
        }
    }

    func testSameIdentityToolDefinitionMetadataSubstitutionRejects() throws {
        let fixture = try Phase4Fixture()
        let schema = fixture.lookup.definition.schemaDefinition
        let substitutions = [
            try makeDefinition(schemaDefinition: schema, title: "Substituted title"),
            try makeDefinition(schemaDefinition: schema, capabilities: [.dataWrite]),
        ]

        for substituted in substitutions {
            let snapshot = try makeInitialSnapshot(definitions: [substituted])
            let lookup = try snapshot.lookup(
                toolID: substituted.toolID,
                version: substituted.version
            )
            let substitutedRequest = try canonicalPhase3Request(
                for: lookup,
                schema: substituted.schemaDefinition,
                proposal: makePhase3Proposal(arguments: makePhase3Arguments()),
                canonicalizationVersion: .v1
            )

            XCTAssertEqual(
                substitutedRequest.canonicalBytes(),
                fixture.canonicalRequest.canonicalBytes()
            )
            XCTAssertNotEqual(substitutedRequest, fixture.canonicalRequest)

            assertPhase4Error(.requestMismatch) {
                _ = try fixture.evaluationInput(lookup: lookup)
            }
        }
    }

    func testFullyCompatibleEvaluationInputSucceeds() throws {
        let fixture = try Phase4Fixture()
        let input = try fixture.evaluationInput()
        XCTAssertEqual(input.canonicalRequest, fixture.canonicalRequest)
        XCTAssertEqual(input.intent, fixture.intent)
        XCTAssertEqual(input.securityContext, fixture.securityContext)
        XCTAssertEqual(input.evaluationTime, fixture.evaluationTime)
        XCTAssertEqual(input.version, .v1)
    }

    func testCanonicalRequestMutationRejectsExactIntent() throws {
        let fixture = try Phase4Fixture()
        let mutated = try makeCanonicalPhase3Request(
            arguments: makePhase3Arguments(memo: "changed")
        )
        assertPhase4Error(.requestMismatch) {
            _ = try fixture.evaluationInput(canonicalRequest: mutated)
        }
    }

    func testCanonicalToolVersionMismatchRejects() throws {
        let fixture = try Phase4Fixture()
        let schema = try makePhase3Schema()
        let arguments = try makePhase3Arguments()
        let versionTwo = try canonicalPhase3Request(
            for: makePhase3Lookup(version: 2),
            schema: schema,
            proposal: makePhase3Proposal(arguments: arguments, version: 2),
            canonicalizationVersion: .v1
        )
        assertPhase4Error(.requestMismatch) {
            _ = try fixture.evaluationInput(canonicalRequest: versionTwo)
        }
    }

    func testSubjectMismatchRejects() throws {
        let fixture = try Phase4Fixture()
        let otherSubject = SubjectID(rawValue: "subject-2")
        let otherContext = try phase4SecurityContext(
            subject: otherSubject,
            attestations: phase4ValidatedAttestations(
                scope: phase4Scope(subject: otherSubject)
            )
        )
        assertPhase4Error(.subjectMismatch) {
            _ = try fixture.evaluationInput(securityContext: otherContext)
        }
    }

    func testTenantMismatchRejects() throws {
        let fixture = try Phase4Fixture()
        let otherTenant = TenantID(rawValue: "tenant-2")
        let otherContext = try phase4SecurityContext(
            tenant: otherTenant,
            attestations: phase4ValidatedAttestations(
                scope: phase4Scope(tenant: otherTenant)
            )
        )
        assertPhase4Error(.tenantMismatch) {
            _ = try fixture.evaluationInput(securityContext: otherContext)
        }
    }

    func testSessionMismatchRejects() throws {
        let fixture = try Phase4Fixture()
        let otherSession = SecuritySessionBinding.session(
            SessionID(rawValue: "session-2")
        )
        let otherContext = try phase4SecurityContext(
            session: otherSession,
            attestations: phase4ValidatedAttestations(
                scope: phase4Scope(session: otherSession)
            )
        )
        assertPhase4Error(.sessionMismatch) {
            _ = try fixture.evaluationInput(securityContext: otherContext)
        }
    }

    func testRequestedCapabilityExcessRejects() throws {
        let fixture = try Phase4Fixture()
        let requested = try EvaluationScopeClaim(
            capabilityScope: IntentCapabilityScope(capabilities: [.dataRead]),
            resourceScope: IntentResourceScope(resources: [
                ResourceID(rawValue: "invoice-1042")
            ])
        )
        assertPhase4Error(.capabilityScopeMismatch) {
            _ = try fixture.evaluationInput(requestedScope: requested)
        }
    }

    func testRequestedResourceExcessRejects() throws {
        let fixture = try Phase4Fixture()
        let requested = try EvaluationScopeClaim(
            capabilityScope: IntentCapabilityScope(capabilities: [.financialTransfer]),
            resourceScope: IntentResourceScope(resources: [
                ResourceID(rawValue: "invoice-other")
            ])
        )
        assertPhase4Error(.resourceScopeMismatch) {
            _ = try fixture.evaluationInput(requestedScope: requested)
        }
    }

    func testRenewalGenerationMismatchRejects() throws {
        let fixture = try Phase4Fixture()
        assertPhase4Error(.renewalMismatch) {
            _ = try fixture.evaluationInput(
                renewal: IntentRenewalGeneration(2)
            )
        }
    }

    func testExpiredEvaluationTimeRejectsWithoutClockRead() throws {
        let fixture = try Phase4Fixture()
        assertPhase4Error(.expired) {
            _ = try fixture.evaluationInput(evaluationTime: phase4Time(110))
        }
    }

    func testProvenanceScopeMismatchRejects() throws {
        let fixture = try Phase4Fixture()
        let mismatched = try phase4Provenance(
            proposalAssessment: fixture.canonicalRequest.proposalAssessment,
            scope: phase4Scope(subject: SubjectID(rawValue: "subject-2"))
        )
        assertPhase4Error(.attestationScopeMismatch) {
            _ = try fixture.evaluationInput(provenance: mismatched)
        }
    }

    func testInfluenceScopeMismatchRejects() throws {
        let fixture = try Phase4Fixture()
        let otherScope = phase4Scope(tenant: TenantID(rawValue: "tenant-2"))
        let provenance = try phase4Provenance(
            proposalAssessment: fixture.canonicalRequest.proposalAssessment,
            scope: otherScope
        )
        let influences = try phase4Influences(
            provenance: provenance,
            proposalAssessment: fixture.canonicalRequest.proposalAssessment,
            scope: otherScope
        )
        assertPhase4Error(.attestationScopeMismatch) {
            _ = try fixture.evaluationInput(influences: influences)
        }
    }

    func testAttestationExpiryIsRecheckedAtEvaluationConstruction() throws {
        let time99 = try phase4Time(99)
        let validity = try phase4Validity(issuedAt: 80, notBefore: 80, expiresAt: 100)
        let scope = phase4Scope()
        let attestations = try phase4ValidatedAttestations(
            scope: scope,
            validity: validity,
            evaluationTime: time99
        )
        let lookup = try makePhase3Lookup()
        let request = try makeCanonicalPhase3Request()
        let context = try phase4SecurityContext(
            validity: validity,
            attestations: attestations,
            evaluationTime: time99
        )
        let intent = try phase4Intent(
            target: .exactRequest(request),
            lookup: lookup,
            validity: validity,
            attestations: attestations,
            evaluationTime: time99
        )
        let provenance = try phase4Provenance(
            scope: scope,
            attestations: attestations,
            evaluationTime: time99
        )
        let influences = try phase4Influences(
            provenance: provenance,
            scope: scope,
            attestations: attestations,
            evaluationTime: time99
        )
        let requested = try EvaluationScopeClaim(
            capabilityScope: IntentCapabilityScope(capabilities: [.financialTransfer]),
            resourceScope: IntentResourceScope(resources: [
                ResourceID(rawValue: "invoice-1042")
            ])
        )
        assertPhase4Error(.expired) {
            _ = try EvaluationInputValidator.validate(
                version: .v1,
                canonicalRequest: request,
                lookup: lookup,
                intent: intent,
                securityContext: context,
                requestedScope: requested,
                provenance: provenance,
                influences: influences,
                hostCapabilityBoundary: phase4HostCapabilityBoundary,
                evaluationTime: phase4Time(100),
                renewalGeneration: IntentRenewalGeneration(1)
            )
        }
    }

    func testInsertionOrderPermutationsProduceEqualCompleteInputs() throws {
        let fixture = try Phase4Fixture()
        let provenanceClaims = try ["zulu", "alpha"].map { value in
            try ProvenanceClaim(
                id: ProvenanceID(validating: "provenance-\(value)"),
                source: .unknown,
                evidenceReferenceID: EvidenceReferenceID(validating: "evidence-\(value)"),
                transformations: []
            )
        }
        let firstProvenance = try phase4Provenance(
            claims: provenanceClaims, influenceCollectionIDs: []
        )
        let secondProvenance = try phase4Provenance(
            claims: Array(provenanceClaims.reversed()), influenceCollectionIDs: []
        )
        let firstInfluences = try phase4Influences(
            claims: [],
            collections: [],
            provenance: firstProvenance
        )
        let secondInfluences = try phase4Influences(
            claims: [],
            collections: [],
            provenance: secondProvenance
        )
        XCTAssertEqual(firstProvenance, secondProvenance)
        XCTAssertEqual(firstInfluences, secondInfluences)
        XCTAssertNotEqual(
            firstProvenance.proposalAssessment, fixture.canonicalRequest.proposalAssessment)
    }

    func testEquivalentCompleteFixturesProduceEqualInputs() throws {
        let first = try Phase4Fixture().evaluationInput()
        let second = try Phase4Fixture().evaluationInput()
        XCTAssertEqual(first, second)
    }

    func testDifferentBoundIdentityValuesRemainUnequal() throws {
        let first = try Phase4Fixture()
        let otherSubject = SubjectID(rawValue: "subject-2")
        let otherContext = try phase4SecurityContext(
            subject: otherSubject,
            attestations: phase4ValidatedAttestations(
                scope: phase4Scope(subject: otherSubject)
            )
        )
        XCTAssertNotEqual(first.securityContext, otherContext)
    }

    func testApplicableAttestationsAreUniqueAndDeterministicallyOrdered() throws {
        let input = try Phase4Fixture().evaluationInput()
        let ids = input.attestations.map(\.id.rawValue)
        XCTAssertEqual(ids, ids.sorted())
        XCTAssertEqual(Set(ids).count, ids.count)
        XCTAssertEqual(ids.count, 4)
    }

    func testEvaluationInputAndSupportingValuesAreSendable() {
        requireSendable(EvaluationScopeClaim.self)
        requireSendable(EvaluationInput.self)
        requireSendable(EvaluationInputVersion.self)
        requireSendable(Phase4Error.self)
    }

    private func requireSendable<Value: Sendable>(_: Value.Type) {}
}
