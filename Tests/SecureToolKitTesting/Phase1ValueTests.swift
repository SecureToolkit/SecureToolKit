import SecureToolKitCore
import XCTest

final class Phase1ValueTests: XCTestCase {
    func testNominalIdentifiersHaveIndependentValueSemantics() {
        let firstSubject = SubjectID(rawValue: "subject-1")
        let sameSubject = SubjectID(rawValue: "subject-1")
        let otherSubject = SubjectID(rawValue: "subject-2")
        let tenant = TenantID(rawValue: "subject-1")

        XCTAssertEqual(firstSubject, sameSubject)
        XCTAssertNotEqual(firstSubject, otherSubject)
        XCTAssertEqual(tenant.rawValue, firstSubject.rawValue)

        acceptSubject(firstSubject)
        acceptTenant(tenant)
    }

    func testUnknownTrustRemainsExplicitAndConservative() {
        let provenance = Provenance(source: .unknown, trustClass: .unknown)

        XCTAssertEqual(provenance.source, .unknown)
        XCTAssertEqual(provenance.trustClass, .unknown)
        XCTAssertNotEqual(provenance.trustClass, .untrusted)
    }

    func testProposalHasImmutableValueSemanticsWithoutCanonicalEncoding() throws {
        let arguments = StructuredObject(fields: [
            StructuredField(
                name: try FieldName(validating: "resource"),
                value: .string("invoice-1042")
            ),
        ])
        let proposal = ToolProposal(
            id: ProposalID(rawValue: "proposal-1"),
            toolID: try ToolID(validating: "payments.submit"),
            toolVersion: try ToolVersion(validating: "1"),
            arguments: arguments,
            provenance: Provenance(source: .model, trustClass: .untrusted),
            influences: []
        )
        let copy = proposal

        XCTAssertEqual(copy, proposal)
        XCTAssertEqual(copy.arguments, arguments)
    }

    func testPolicyOutcomeIsOnlyNonAuthoritativeEvidence() {
        let decision = PolicyDecision(
            id: DecisionID(rawValue: "decision-1"),
            policyID: PolicyID(rawValue: "policy-1"),
            policyVersion: PolicyVersion(rawValue: "1"),
            outcome: .allow,
            reason: PolicyReasonCode(rawValue: "phase-1-placeholder")
        )

        acceptDecision(decision)
        XCTAssertEqual(decision.outcome, .allow)
    }

    func testPublicValuesSatisfyStrictConcurrencyContracts() {
        requireSendable(ToolID.self)
        requireSendable(ToolDefinition.self)
        requireSendable(ToolProposal.self)
        requireSendable(UserIntentEnvelope.self)
        requireSendable(SecurityContext.self)
        requireSendable(Provenance.self)
        requireSendable(Influence.self)
        requireSendable(TrustClass.self)
        requireSendable(Capability.self)
        requireSendable(PolicyDecision.self)
        requireSendable(Authorization.self)
        requireSendable(ApprovalChallenge.self)
        requireSendable(AuditEvent.self)
    }

    private func acceptSubject(_: SubjectID) {}

    private func acceptTenant(_: TenantID) {}

    private func acceptDecision(_: PolicyDecision) {}

    private func requireSendable<Value: Sendable>(_: Value.Type) {}
}
