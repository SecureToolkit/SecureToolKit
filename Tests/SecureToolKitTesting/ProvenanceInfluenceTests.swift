import SecureToolKitCore
import XCTest

final class ProvenanceInfluenceTests: XCTestCase {
    func testMissingProvenanceIsExplicitlyUnknown() throws {
        let result = try phase4Provenance(claims: [])
        XCTAssertEqual(result.records, [])
        XCTAssertEqual(result.coverage, .unknown)
    }

    func testModelSourceRemainsUntrustedWithoutEvidence() throws {
        let claim = try ProvenanceClaim(
            id: ProvenanceID(validating: "model-source"),
            source: .modelOutput,
            evidenceReferenceID: EvidenceReferenceID(validating: "model-reference"),
            transformations: [.generatedByModel]
        )
        let result = try phase4Provenance(claims: [claim])
        XCTAssertEqual(result.records.first?.verification, .unverified)
        XCTAssertEqual(result.records.first?.trust, .untrusted)
    }

    func testHostGeneratedAndToolOutputContentRemainUntrustedWithoutEvidence() throws {
        let sources: [ProvenanceSourceKind] = [.hostGeneratedValue, .toolOutput]
        let claims = try sources.enumerated().map { index, source in
            try ProvenanceClaim(
                id: ProvenanceID(validating: "source-\(index)"),
                source: source,
                evidenceReferenceID: EvidenceReferenceID(validating: "evidence-\(index)"),
                transformations: []
            )
        }
        let result = try phase4Provenance(claims: claims)
        XCTAssertTrue(result.records.allSatisfy { $0.trust == .untrusted })
        XCTAssertTrue(result.records.allSatisfy { $0.attestation == nil })
    }

    func testCorrectProvenanceAuthorityCreatesHostVerifiedRecord() throws {
        let result = try phase4Provenance()
        XCTAssertEqual(result.records.first?.verification, .hostVerified)
        XCTAssertEqual(result.records.first?.trust, .hostVerified)
        XCTAssertEqual(result.records.first?.attestation?.role, .provenanceAuthority)
    }

    func testWrongAttestationFactCannotUpgradeProvenance() throws {
        let claim = try ProvenanceClaim(
            id: ProvenanceID(validating: "provenance-1"),
            source: .documentContent,
            evidenceReferenceID: EvidenceReferenceID(validating: "evidence-1"),
            transformations: [],
            attestationID: HostAttestationID(validating: "attestation-provenance")
        )
        assertPhase4Error(.attestationFactMismatch) {
            _ = try phase4Provenance(
                claims: [claim],
                attestations: phase4ValidatedAttestations()
            )
        }
    }

    func testExpiredProvenanceEvidenceRejects() throws {
        let validity = try phase4Validity(issuedAt: 80, notBefore: 80, expiresAt: 100)
        let attestations = try phase4ValidatedAttestations(
            validity: validity,
            evaluationTime: phase4Time(99)
        )
        assertPhase4Error(.expired) {
            _ = try phase4Provenance(
                attestations: attestations,
                evaluationTime: phase4Time(100)
            )
        }
    }

    func testProvenanceScopeMismatchRejects() throws {
        let attestations = try phase4ValidatedAttestations()
        assertPhase4Error(.attestationScopeMismatch) {
            _ = try phase4Provenance(
                scope: phase4Scope(subject: SubjectID(rawValue: "subject-2")),
                attestations: attestations
            )
        }
    }

    func testSemanticTransformationsPreventTrustUpgrade() throws {
        for transformation in [
            ProvenanceTransformation.summarized,
            .translated,
            .generatedByModel,
            .combined,
        ] {
            let claim = try ProvenanceClaim(
                id: ProvenanceID(validating: "provenance-1"),
                source: .documentContent,
                evidenceReferenceID: EvidenceReferenceID(validating: "evidence-1"),
                transformations: [transformation],
                attestationID: HostAttestationID(validating: "attestation-provenance")
            )
            assertPhase4Error(.invalidTrustUpgrade) {
                _ = try phase4Provenance(claims: [claim])
            }
        }
    }

    func testAllowedTransformationOrderingIsPreserved() throws {
        let transformations: [ProvenanceTransformation] = [.redacted, .extracted, .filtered]
        let claim = try ProvenanceClaim(
            id: ProvenanceID(validating: "provenance-1"),
            source: .documentContent,
            evidenceReferenceID: EvidenceReferenceID(validating: "evidence-1"),
            transformations: transformations,
            attestationID: HostAttestationID(validating: "attestation-provenance")
        )
        let result = try phase4Provenance(claims: [claim])
        XCTAssertEqual(result.records.first?.transformations, transformations)
    }

    func testDuplicateProvenanceIDsReject() throws {
        let claim = try ProvenanceClaim(
            id: ProvenanceID(validating: "duplicate-provenance"),
            source: .unknown,
            evidenceReferenceID: EvidenceReferenceID(validating: "evidence-1"),
            transformations: []
        )
        assertPhase4Error(.invalidProposalAssessment) {
            _ = try makePhase3ProposalAssessment(
                proposal: makePhase3Proposal(arguments: makePhase3Arguments()),
                provenanceIDs: [claim.id, claim.id]
            )
        }
    }

    func testProvenanceRecordAndTransformationLimitsReject() throws {
        let excessiveTransformations = Array(
            repeating: ProvenanceTransformation.extracted,
            count: Phase4Limits.maximumProvenanceTransformations + 1
        )
        let excessiveClaim = try ProvenanceClaim(
            id: ProvenanceID(validating: "provenance-large"),
            source: .unknown,
            evidenceReferenceID: EvidenceReferenceID(validating: "evidence-large"),
            transformations: excessiveTransformations
        )
        assertPhase4Error(.resourceLimitExceeded) {
            _ = try phase4Provenance(claims: [excessiveClaim])
        }

        let claims = try (0...Phase4Limits.maximumProvenanceRecords).map { index in
            try ProvenanceClaim(
                id: ProvenanceID(validating: "provenance-\(index)"),
                source: .unknown,
                evidenceReferenceID: EvidenceReferenceID(validating: "evidence-\(index)"),
                transformations: []
            )
        }
        assertPhase4Error(.resourceLimitExceeded) {
            _ = try phase4Provenance(claims: claims)
        }
    }

    func testProvenanceOrderingIgnoresInsertionOrder() throws {
        let claims = try ["zulu", "alpha"].map { value in
            try ProvenanceClaim(
                id: ProvenanceID(validating: "provenance-\(value)"),
                source: .unknown,
                evidenceReferenceID: EvidenceReferenceID(validating: "evidence-\(value)"),
                transformations: []
            )
        }
        let first = try phase4Provenance(claims: claims)
        let second = try phase4Provenance(claims: Array(claims.reversed()))
        XCTAssertEqual(first, second)
        XCTAssertEqual(
            first.records.map(\.id.rawValue),
            ["provenance-alpha", "provenance-zulu"]
        )
    }

    func testEmptyUnknownInfluenceDiffersFromEmptyComplete() throws {
        let provenance = try phase4Provenance(claims: [], influenceCollectionIDs: [])
        let unknown = try phase4Influences(
            claims: [],
            collections: [],
            provenance: provenance
        )
        let completeProvenance = try phase4Provenance(claims: [])
        let complete = try phase4Influences(
            claims: [],
            collections: [
                InfluenceCollectionClaim(
                    boundaryID: CollectionBoundaryID(validating: "collector-main"),
                    completeness: .complete(
                        attestationID: HostAttestationID(
                            validating: "attestation-collection"
                        )
                    )
                )
            ],
            provenance: completeProvenance
        )
        XCTAssertNotEqual(unknown, complete)
        XCTAssertEqual(unknown.unassignedCompleteness, .unknown)
        XCTAssertEqual(complete.collections.first?.completeness, .complete)
    }

    func testCompleteInfluenceRequiresCollectorEvidence() throws {
        let provenance = try phase4Provenance(claims: [])
        let collection = try InfluenceCollectionClaim(
            boundaryID: CollectionBoundaryID(validating: "collector-main"),
            completeness: .complete(
                attestationID: HostAttestationID(validating: "attestation-collection")
            )
        )
        assertPhase4Error(.invalidInfluenceCompleteness) {
            _ = try phase4Influences(
                claims: [],
                collections: [collection],
                provenance: provenance,
                attestations: phase4ValidatedAttestations()
            )
        }
    }

    func testPartialAndUnknownCompletenessRemainDistinct() throws {
        let provenance = try phase4Provenance(claims: [])
        let boundary = try CollectionBoundaryID(validating: "collector-main")
        let partial = try phase4Influences(
            claims: [],
            collections: [
                InfluenceCollectionClaim(boundaryID: boundary, completeness: .partial)
            ],
            provenance: provenance
        )
        let unknown = try phase4Influences(
            claims: [],
            collections: [
                InfluenceCollectionClaim(boundaryID: boundary, completeness: .unknown)
            ],
            provenance: provenance
        )
        XCTAssertEqual(partial.collections.first?.completeness, .partial)
        XCTAssertEqual(unknown.collections.first?.completeness, .unknown)
        XCTAssertNotEqual(partial, unknown)
    }

    func testMultipleCollectorsRemainSeparatelyBoundedAndSorted() throws {
        let collections = try ["zulu-boundary", "alpha-boundary"].map {
            try InfluenceCollectionClaim(
                boundaryID: CollectionBoundaryID(validating: $0),
                completeness: .partial
            )
        }
        let assessment = try makePhase3ProposalAssessment(
            proposal: makePhase3Proposal(arguments: makePhase3Arguments()),
            provenanceIDs: [],
            influenceCollectionIDs: collections.map(\.boundaryID)
        )
        let provenance = try phase4Provenance(
            claims: [],
            proposalAssessment: assessment,
            influenceCollectionIDs: collections.map(\.boundaryID)
        )
        let result = try phase4Influences(
            claims: [],
            collections: collections,
            provenance: provenance,
            proposalAssessment: assessment
        )
        XCTAssertEqual(
            result.collections.map(\.boundaryID.rawValue),
            ["alpha-boundary", "zulu-boundary"]
        )
        XCTAssertEqual(result.collections.count, 2)
    }

    func testDuplicateInfluenceIDsReject() throws {
        let provenance = try phase4Provenance(claims: [])
        let claim = try InfluenceClaim(
            id: InfluenceID(validating: "duplicate-influence"),
            kind: .unknown,
            evidenceReferenceID: EvidenceReferenceID(validating: "evidence-1"),
            provenanceID: nil,
            parentIDs: [],
            collectionBoundaryID: CollectionBoundaryID(validating: "collector-main")
        )
        assertPhase4Error(.duplicateInfluenceID) {
            _ = try phase4Influences(
                claims: [claim, claim],
                collections: [],
                provenance: provenance
            )
        }
    }

    func testMissingInfluenceParentRejects() throws {
        let provenance = try phase4Provenance(claims: [])
        let claim = try InfluenceClaim(
            id: InfluenceID(validating: "child"),
            kind: .document,
            evidenceReferenceID: EvidenceReferenceID(validating: "evidence-child"),
            provenanceID: nil,
            parentIDs: [InfluenceID(validating: "missing-parent")],
            collectionBoundaryID: CollectionBoundaryID(validating: "collector-main")
        )
        assertPhase4Error(.missingInfluenceParent) {
            _ = try phase4Influences(
                claims: [claim],
                collections: [],
                provenance: provenance
            )
        }
    }

    func testInfluenceCycleRejects() throws {
        let provenance = try phase4Provenance(claims: [])
        let boundary = try CollectionBoundaryID(validating: "collector-main")
        let first = try InfluenceClaim(
            id: InfluenceID(validating: "first"),
            kind: .document,
            evidenceReferenceID: EvidenceReferenceID(validating: "evidence-first"),
            provenanceID: nil,
            parentIDs: [InfluenceID(validating: "second")],
            collectionBoundaryID: boundary
        )
        let second = try InfluenceClaim(
            id: InfluenceID(validating: "second"),
            kind: .modelOutput,
            evidenceReferenceID: EvidenceReferenceID(validating: "evidence-second"),
            provenanceID: nil,
            parentIDs: [InfluenceID(validating: "first")],
            collectionBoundaryID: boundary
        )
        assertPhase4Error(.influenceCycle) {
            _ = try phase4Influences(
                claims: [first, second],
                collections: [],
                provenance: provenance
            )
        }
    }

    func testInfluenceParentCannotCrossCollectionBoundary() throws {
        let provenance = try phase4Provenance(claims: [])
        let parent = try InfluenceClaim(
            id: InfluenceID(validating: "parent"),
            kind: .userPrompt,
            evidenceReferenceID: EvidenceReferenceID(validating: "evidence-parent"),
            provenanceID: nil,
            parentIDs: [],
            collectionBoundaryID: CollectionBoundaryID(validating: "boundary-one")
        )
        let child = try InfluenceClaim(
            id: InfluenceID(validating: "child"),
            kind: .document,
            evidenceReferenceID: EvidenceReferenceID(validating: "evidence-child"),
            provenanceID: nil,
            parentIDs: [parent.id],
            collectionBoundaryID: CollectionBoundaryID(validating: "boundary-two")
        )
        assertPhase4Error(.collectionBoundaryMismatch) {
            _ = try phase4Influences(
                claims: [child, parent],
                collections: [],
                provenance: provenance
            )
        }
    }

    func testInfluenceRequiresReferencedProvenance() throws {
        let provenance = try phase4Provenance(claims: [])
        let claim = try InfluenceClaim(
            id: InfluenceID(validating: "influence-1"),
            kind: .toolOutput,
            evidenceReferenceID: EvidenceReferenceID(validating: "tool-output-reference"),
            provenanceID: ProvenanceID(validating: "missing-provenance"),
            parentIDs: [],
            collectionBoundaryID: CollectionBoundaryID(validating: "collector-main")
        )
        assertPhase4Error(.invalidProvenance) {
            _ = try phase4Influences(
                claims: [claim],
                collections: [],
                provenance: provenance
            )
        }
    }

    func testInfluenceOrderingIsDeterministic() throws {
        let provenance = try phase4Provenance(claims: [])
        let boundary = try CollectionBoundaryID(validating: "collector-main")
        let claims = try ["zulu", "alpha"].map { value in
            try InfluenceClaim(
                id: InfluenceID(validating: "influence-\(value)"),
                kind: .unknown,
                evidenceReferenceID: EvidenceReferenceID(validating: "evidence-\(value)"),
                provenanceID: nil,
                parentIDs: [],
                collectionBoundaryID: boundary
            )
        }
        let first = try phase4Influences(
            claims: claims,
            collections: [],
            provenance: provenance
        )
        let second = try phase4Influences(
            claims: Array(claims.reversed()),
            collections: [],
            provenance: provenance
        )
        XCTAssertEqual(first, second)
        XCTAssertEqual(
            first.records.map(\.id.rawValue),
            ["influence-alpha", "influence-zulu"]
        )
    }

    func testInfluenceNodeLimitRejectsBeforeTraversal() throws {
        let provenance = try phase4Provenance(claims: [])
        let boundary = try CollectionBoundaryID(validating: "collector-main")
        let claims = try (0...Phase4Limits.maximumInfluenceRecords).map { index in
            try InfluenceClaim(
                id: InfluenceID(validating: "influence-\(index)"),
                kind: .unknown,
                evidenceReferenceID: EvidenceReferenceID(validating: "evidence-\(index)"),
                provenanceID: nil,
                parentIDs: [],
                collectionBoundaryID: boundary
            )
        }
        assertPhase4Error(.resourceLimitExceeded) {
            _ = try phase4Influences(
                claims: claims,
                collections: [],
                provenance: provenance
            )
        }
    }

    func testInfluenceEdgeLimitRejects() throws {
        let provenance = try phase4Provenance(claims: [])
        let boundary = try CollectionBoundaryID(validating: "collector-main")
        var claims: [InfluenceClaim] = []
        for index in 0..<Phase4Limits.maximumInfluenceRecords {
            let possibleParents = claims.suffix(3).map(\.id)
            claims.append(
                try InfluenceClaim(
                    id: InfluenceID(validating: "influence-\(index)"),
                    kind: .unknown,
                    evidenceReferenceID: EvidenceReferenceID(validating: "evidence-\(index)"),
                    provenanceID: nil,
                    parentIDs: possibleParents,
                    collectionBoundaryID: boundary
                )
            )
        }
        XCTAssertGreaterThan(
            claims.reduce(0) { $0 + $1.parentIDs.count },
            Phase4Limits.maximumInfluenceEdges
        )
        assertPhase4Error(.resourceLimitExceeded) {
            _ = try phase4Influences(
                claims: claims,
                collections: [],
                provenance: provenance
            )
        }
    }

    func testInfluenceMayBeAbsentFromCanonicalArguments() throws {
        let fixture = try Phase4Fixture()
        XCTAssertTrue(
            fixture.influences.records.contains {
                $0.evidenceReferenceID.rawValue == "document-reference"
            }
        )
        XCTAssertFalse(
            String(decoding: fixture.canonicalRequest.canonicalBytes(), as: UTF8.self)
                .contains("document-reference")
        )
    }

    func testLineagePublicValuesAreSendable() {
        requireSendable(ProvenanceClaim.self)
        requireSendable(ValidatedProvenanceRecord.self)
        requireSendable(ValidatedProvenanceSet.self)
        requireSendable(InfluenceClaim.self)
        requireSendable(ValidatedInfluenceRecord.self)
        requireSendable(ValidatedInfluenceSet.self)
    }

    private func requireSendable<Value: Sendable>(_: Value.Type) {}
}
