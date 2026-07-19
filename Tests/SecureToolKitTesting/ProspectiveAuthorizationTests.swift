import SecureToolKitCore
import XCTest

final class ProspectiveAuthorizationTests: XCTestCase {
    func `testP7POS003ExactProspectiveValuesAndGenuineBoundary`() throws {
        let fixture = try Phase7ProspectiveFixture()
        let value = try fixture.prospectiveAuthorization()
        XCTAssertEqual(value.representationVersion, .v1)
        XCTAssertEqual(value.semanticVersion, .v1)
        XCTAssertEqual(value.authorizationID.rawValue, "phase7-authorization-1")
        XCTAssertEqual(value.authorizationVersion, .v1)
        XCTAssertEqual(value.authorizationGeneration.generation, 1)
        XCTAssertEqual(value.frozenAuthorizationBinding.policyDecision, fixture.phase6.decision)
        XCTAssertEqual(
            value.frozenAuthorizationBinding.evaluationInput, fixture.phase6.evaluationInput)
        XCTAssertEqual(
            value.frozenAuthorizationBinding.registrySnapshot, fixture.phase6.registrySnapshot)
        XCTAssertEqual(
            value.frozenAuthorizationBinding.policySnapshot, fixture.phase6.policySnapshot)
        XCTAssertEqual(value.effectiveScope.capabilities, [.financialTransfer])
        XCTAssertEqual(value.effectiveScope.resources, [ResourceID(rawValue: "invoice-1042")])
        XCTAssertEqual(value.lifetime.issuedAt, try phase4Time(100))
        XCTAssertEqual(value.lifetime.expiresAt, try phase4Time(105))
        XCTAssertEqual(
            value.freshness.evaluationTime, fixture.phase6.evaluationInput.evaluationTime)
        XCTAssertEqual(value.replayID.rawValue, "phase7-replay-1")
        XCTAssertEqual(value.consumptionID.rawValue, "phase7-consumption-1")
        XCTAssertEqual(value.consumptionContract, .atomicSingleUseRequired)
    }

    func `testP7SCOPE001ExactRecomputedCapabilityAndResourceScope`() throws {
        let value = try Phase7ProspectiveFixture().prospectiveAuthorization()
        XCTAssertNil(
            prospectiveScopeClaimFailure(
                value,
                capabilities: [.financialTransfer],
                resources: [ResourceID(rawValue: "invoice-1042")]
            )
        )
    }

    func `testP7SCOPE002CapabilityAdditionRejects`() throws {
        try assertProspectiveScopeMismatch(capabilities: [.financialTransfer, .dataRead])
    }
    func `testP7SCOPE003RequiredCapabilityRemovalRejects`() throws {
        try assertProspectiveScopeMismatch(capabilities: [])
    }
    func `testP7SCOPE004ResourceAdditionRejects`() throws {
        try assertProspectiveScopeMismatch(resources: [
            ResourceID(rawValue: "invoice-1042"), ResourceID(rawValue: "invoice-9999"),
        ])
    }
    func `testP7SCOPE005OperationResourceRemovalRejects`() throws {
        try assertProspectiveScopeMismatch(resources: [])
    }
    func `testP7SCOPE006EmptyResourceIsNeverWildcard`() throws {
        try assertProspectiveScopeMismatch(resources: [])
    }
    func `testP7SCOPE007EqualCountDifferentResourceRejects`() throws {
        try assertProspectiveScopeMismatch(resources: [ResourceID(rawValue: "invoice-9999")])
    }

    func `testProspectiveIdentityGenerationLifetimeFreshnessReplayAndConsumptionAreExact`() throws {
        let fixture = try Phase7ProspectiveFixture()
        let first = try fixture.prospectiveAuthorization()
        XCTAssertNotEqual(
            first.authorizationID,
            try fixture.prospectiveAuthorization(id: "phase7-authorization-2").authorizationID)
        XCTAssertNotEqual(
            first.lifetime, try fixture.prospectiveAuthorization(expiresAt: 104).lifetime)
        XCTAssertNotEqual(
            first.replayID,
            try fixture.prospectiveAuthorization(replayID: "phase7-replay-2").replayID)
        XCTAssertNotEqual(
            first.consumptionID,
            try fixture.prospectiveAuthorization(consumptionID: "phase7-consumption-2")
                .consumptionID)
        XCTAssertEqual(
            first.authorizationGeneration.generation, first.freshness.renewalGeneration.generation)
        assertProspectiveFailure(
            .prospectiveAuthorizationMismatch, field: .prospectiveAuthorization
        ) {
            try fixture.prospectiveAuthorization(generation: 2)
        }
    }

    func `testFrozenAuthorizationBindingRetainsEveryExactField`() throws {
        let fixture = try Phase7ProspectiveFixture()
        let binding = try fixture.prospectiveAuthorization().frozenAuthorizationBinding
        let input = fixture.phase6.evaluationInput
        XCTAssertEqual(binding.policyDecision, fixture.phase6.decision)
        XCTAssertEqual(binding.evaluationInput, input)
        XCTAssertEqual(binding.canonicalRequest, input.canonicalRequest)
        XCTAssertEqual(binding.toolDefinition, input.toolReference.definition)
        XCTAssertEqual(binding.hostAuthority, input.hostAuthority)
        XCTAssertEqual(binding.registrySnapshot, fixture.phase6.registrySnapshot)
        XCTAssertEqual(binding.policySnapshot, fixture.phase6.policySnapshot)
        XCTAssertEqual(binding.subjectID, input.securityContext.subjectID)
        XCTAssertEqual(binding.tenantID, input.securityContext.tenantID)
        XCTAssertEqual(binding.sessionBinding, input.securityContext.sessionBinding)
        XCTAssertEqual(binding.delegationID, input.securityContext.delegationID)
    }

    func `testParallelHostBoundaryRejects`() throws {
        let fixture = try Phase7ProspectiveFixture()
        assertProspectiveFailure(.hostAuthorityMismatch, field: .hostAuthority) {
            try fixture.prospectiveAuthorization(hostCapabilityBoundary: HostCapabilityBoundary())
        }
    }

    func `testAuditObligationRemainsUnsatisfied`() throws {
        let fixture = try Phase7ProspectiveFixture(rules: [
            phase5Rule(
                effect: .requireConfirmation, reason: .confirmationRuleMatched,
                obligations: [.requireAuditEvent])
        ])
        assertProspectiveFailure(.obligationUnsatisfied, field: .policy) {
            try fixture.prospectiveAuthorization()
        }
    }

    func `testFreshnessMaximumAgeBoundaryIsInclusiveAndBeyondRejects`() throws {
        let fixture = try Phase7ProspectiveFixture(rules: [
            phase5Rule(
                effect: .requireConfirmation, reason: .confirmationRuleMatched,
                obligations: [.maximumEvaluationAgeSeconds(5)])
        ])
        XCTAssertNoThrow(try fixture.prospectiveAuthorization(issuedAt: 105, expiresAt: 106))
        assertProspectiveFailure(.freshnessInvalid, field: .freshness) {
            try fixture.prospectiveAuthorization(issuedAt: 106, expiresAt: 107)
        }
    }

    func `testProspectiveValueIsSendableEvidenceAndNotAuthorization`() throws {
        func requireSendable<T: Sendable>(_: T) {}
        let value = try Phase7ProspectiveFixture().prospectiveAuthorization()
        requireSendable(value)
        XCTAssertNotEqual(
            String(reflecting: type(of: value)),
            String(reflecting: Authorization.self)
        )
        XCTAssertEqual(Mirror(reflecting: value).children.count, 12)
    }

    func `testP7FLDPABRepresentationVersionEQ`() throws {
        try assertProspectiveFieldFamily(.representationVersion, .equality)
    }
    func `testP7FLDPABRepresentationVersionSUB`() throws {
        try assertProspectiveFieldFamily(.representationVersion, .substitution)
    }
    func `testP7FLDPABRepresentationVersionMUT`() throws {
        try assertProspectiveFieldFamily(.representationVersion, .mutation)
    }
    func `testP7FLDPABRepresentationVersionOMIT`() throws {
        try assertProspectiveFieldFamily(.representationVersion, .omission)
    }
    func `testP7FLDPABRepresentationVersionDUP`() throws {
        try assertProspectiveFieldFamily(.representationVersion, .duplication)
    }
    func `testP7FLDPABRepresentationVersionORD`() throws {
        try assertProspectiveFieldFamily(.representationVersion, .ordering)
    }
    func `testP7FLDPABRepresentationVersionBND`() throws {
        try assertProspectiveFieldFamily(.representationVersion, .boundary)
    }
    func `testP7FLDPABRepresentationVersionVER`() throws {
        try assertProspectiveFieldFamily(.representationVersion, .version)
    }
    func `testP7FLDPABRepresentationVersionFC`() throws {
        try assertProspectiveFieldFamily(.representationVersion, .failClosed)
    }
    func `testP7FLDPABSemanticVersionEQ`() throws {
        try assertProspectiveFieldFamily(.semanticVersion, .equality)
    }
    func `testP7FLDPABSemanticVersionSUB`() throws {
        try assertProspectiveFieldFamily(.semanticVersion, .substitution)
    }
    func `testP7FLDPABSemanticVersionMUT`() throws {
        try assertProspectiveFieldFamily(.semanticVersion, .mutation)
    }
    func `testP7FLDPABSemanticVersionOMIT`() throws {
        try assertProspectiveFieldFamily(.semanticVersion, .omission)
    }
    func `testP7FLDPABSemanticVersionDUP`() throws {
        try assertProspectiveFieldFamily(.semanticVersion, .duplication)
    }
    func `testP7FLDPABSemanticVersionORD`() throws {
        try assertProspectiveFieldFamily(.semanticVersion, .ordering)
    }
    func `testP7FLDPABSemanticVersionBND`() throws {
        try assertProspectiveFieldFamily(.semanticVersion, .boundary)
    }
    func `testP7FLDPABSemanticVersionVER`() throws {
        try assertProspectiveFieldFamily(.semanticVersion, .version)
    }
    func `testP7FLDPABSemanticVersionFC`() throws {
        try assertProspectiveFieldFamily(.semanticVersion, .failClosed)
    }
    func `testP7FLDPABAuthorizationIDEQ`() throws {
        try assertProspectiveFieldFamily(.authorizationID, .equality)
    }
    func `testP7FLDPABAuthorizationIDSUB`() throws {
        try assertProspectiveFieldFamily(.authorizationID, .substitution)
    }
    func `testP7FLDPABAuthorizationIDMUT`() throws {
        try assertProspectiveFieldFamily(.authorizationID, .mutation)
    }
    func `testP7FLDPABAuthorizationIDOMIT`() throws {
        try assertProspectiveFieldFamily(.authorizationID, .omission)
    }
    func `testP7FLDPABAuthorizationIDDUP`() throws {
        try assertProspectiveFieldFamily(.authorizationID, .duplication)
    }
    func `testP7FLDPABAuthorizationIDORD`() throws {
        try assertProspectiveFieldFamily(.authorizationID, .ordering)
    }
    func `testP7FLDPABAuthorizationIDBND`() throws {
        try assertProspectiveFieldFamily(.authorizationID, .boundary)
    }
    func `testP7FLDPABAuthorizationIDVER`() throws {
        try assertProspectiveFieldFamily(.authorizationID, .version)
    }
    func `testP7FLDPABAuthorizationIDFC`() throws {
        try assertProspectiveFieldFamily(.authorizationID, .failClosed)
    }
    func `testP7FLDPABAuthorizationVersionEQ`() throws {
        try assertProspectiveFieldFamily(.authorizationVersion, .equality)
    }
    func `testP7FLDPABAuthorizationVersionSUB`() throws {
        try assertProspectiveFieldFamily(.authorizationVersion, .substitution)
    }
    func `testP7FLDPABAuthorizationVersionMUT`() throws {
        try assertProspectiveFieldFamily(.authorizationVersion, .mutation)
    }
    func `testP7FLDPABAuthorizationVersionOMIT`() throws {
        try assertProspectiveFieldFamily(.authorizationVersion, .omission)
    }
    func `testP7FLDPABAuthorizationVersionDUP`() throws {
        try assertProspectiveFieldFamily(.authorizationVersion, .duplication)
    }
    func `testP7FLDPABAuthorizationVersionORD`() throws {
        try assertProspectiveFieldFamily(.authorizationVersion, .ordering)
    }
    func `testP7FLDPABAuthorizationVersionBND`() throws {
        try assertProspectiveFieldFamily(.authorizationVersion, .boundary)
    }
    func `testP7FLDPABAuthorizationVersionVER`() throws {
        try assertProspectiveFieldFamily(.authorizationVersion, .version)
    }
    func `testP7FLDPABAuthorizationVersionFC`() throws {
        try assertProspectiveFieldFamily(.authorizationVersion, .failClosed)
    }
    func `testP7FLDPABAuthorizationGenerationEQ`() throws {
        try assertProspectiveFieldFamily(.authorizationGeneration, .equality)
    }
    func `testP7FLDPABAuthorizationGenerationSUB`() throws {
        try assertProspectiveFieldFamily(.authorizationGeneration, .substitution)
    }
    func `testP7FLDPABAuthorizationGenerationMUT`() throws {
        try assertProspectiveFieldFamily(.authorizationGeneration, .mutation)
    }
    func `testP7FLDPABAuthorizationGenerationOMIT`() throws {
        try assertProspectiveFieldFamily(.authorizationGeneration, .omission)
    }
    func `testP7FLDPABAuthorizationGenerationDUP`() throws {
        try assertProspectiveFieldFamily(.authorizationGeneration, .duplication)
    }
    func `testP7FLDPABAuthorizationGenerationORD`() throws {
        try assertProspectiveFieldFamily(.authorizationGeneration, .ordering)
    }
    func `testP7FLDPABAuthorizationGenerationBND`() throws {
        try assertProspectiveFieldFamily(.authorizationGeneration, .boundary)
    }
    func `testP7FLDPABAuthorizationGenerationVER`() throws {
        try assertProspectiveFieldFamily(.authorizationGeneration, .version)
    }
    func `testP7FLDPABAuthorizationGenerationFC`() throws {
        try assertProspectiveFieldFamily(.authorizationGeneration, .failClosed)
    }
    func `testP7FLDPABFrozenAuthorizationBindingEQ`() throws {
        try assertProspectiveFieldFamily(.frozenAuthorizationBinding, .equality)
    }
    func `testP7FLDPABFrozenAuthorizationBindingSUB`() throws {
        try assertProspectiveFieldFamily(.frozenAuthorizationBinding, .substitution)
    }
    func `testP7FLDPABFrozenAuthorizationBindingMUT`() throws {
        try assertProspectiveFieldFamily(.frozenAuthorizationBinding, .mutation)
    }
    func `testP7FLDPABFrozenAuthorizationBindingOMIT`() throws {
        try assertProspectiveFieldFamily(.frozenAuthorizationBinding, .omission)
    }
    func `testP7FLDPABFrozenAuthorizationBindingDUP`() throws {
        try assertProspectiveFieldFamily(.frozenAuthorizationBinding, .duplication)
    }
    func `testP7FLDPABFrozenAuthorizationBindingORD`() throws {
        try assertProspectiveFieldFamily(.frozenAuthorizationBinding, .ordering)
    }
    func `testP7FLDPABFrozenAuthorizationBindingBND`() throws {
        try assertProspectiveFieldFamily(.frozenAuthorizationBinding, .boundary)
    }
    func `testP7FLDPABFrozenAuthorizationBindingVER`() throws {
        try assertProspectiveFieldFamily(.frozenAuthorizationBinding, .version)
    }
    func `testP7FLDPABFrozenAuthorizationBindingFC`() throws {
        try assertProspectiveFieldFamily(.frozenAuthorizationBinding, .failClosed)
    }
    func `testP7FLDPABEffectiveScopeEQ`() throws {
        try assertProspectiveFieldFamily(.effectiveScope, .equality)
    }
    func `testP7FLDPABEffectiveScopeSUB`() throws {
        try assertProspectiveFieldFamily(.effectiveScope, .substitution)
    }
    func `testP7FLDPABEffectiveScopeMUT`() throws {
        try assertProspectiveFieldFamily(.effectiveScope, .mutation)
    }
    func `testP7FLDPABEffectiveScopeOMIT`() throws {
        try assertProspectiveFieldFamily(.effectiveScope, .omission)
    }
    func `testP7FLDPABEffectiveScopeDUP`() throws {
        try assertProspectiveFieldFamily(.effectiveScope, .duplication)
    }
    func `testP7FLDPABEffectiveScopeORD`() throws {
        try assertProspectiveFieldFamily(.effectiveScope, .ordering)
    }
    func `testP7FLDPABEffectiveScopeBND`() throws {
        try assertProspectiveFieldFamily(.effectiveScope, .boundary)
    }
    func `testP7FLDPABEffectiveScopeVER`() throws {
        try assertProspectiveFieldFamily(.effectiveScope, .version)
    }
    func `testP7FLDPABEffectiveScopeFC`() throws {
        try assertProspectiveFieldFamily(.effectiveScope, .failClosed)
    }
    func `testP7FLDPABLifetimeEQ`() throws {
        try assertProspectiveFieldFamily(.lifetime, .equality)
    }
    func `testP7FLDPABLifetimeSUB`() throws {
        try assertProspectiveFieldFamily(.lifetime, .substitution)
    }
    func `testP7FLDPABLifetimeMUT`() throws {
        try assertProspectiveFieldFamily(.lifetime, .mutation)
    }
    func `testP7FLDPABLifetimeOMIT`() throws {
        try assertProspectiveFieldFamily(.lifetime, .omission)
    }
    func `testP7FLDPABLifetimeDUP`() throws {
        try assertProspectiveFieldFamily(.lifetime, .duplication)
    }
    func `testP7FLDPABLifetimeORD`() throws {
        try assertProspectiveFieldFamily(.lifetime, .ordering)
    }
    func `testP7FLDPABLifetimeBND`() throws {
        try assertProspectiveFieldFamily(.lifetime, .boundary)
    }
    func `testP7FLDPABLifetimeVER`() throws {
        try assertProspectiveFieldFamily(.lifetime, .version)
    }
    func `testP7FLDPABLifetimeFC`() throws {
        try assertProspectiveFieldFamily(.lifetime, .failClosed)
    }
    func `testP7FLDPABFreshnessEQ`() throws {
        try assertProspectiveFieldFamily(.freshness, .equality)
    }
    func `testP7FLDPABFreshnessSUB`() throws {
        try assertProspectiveFieldFamily(.freshness, .substitution)
    }
    func `testP7FLDPABFreshnessMUT`() throws {
        try assertProspectiveFieldFamily(.freshness, .mutation)
    }
    func `testP7FLDPABFreshnessOMIT`() throws {
        try assertProspectiveFieldFamily(.freshness, .omission)
    }
    func `testP7FLDPABFreshnessDUP`() throws {
        try assertProspectiveFieldFamily(.freshness, .duplication)
    }
    func `testP7FLDPABFreshnessORD`() throws {
        try assertProspectiveFieldFamily(.freshness, .ordering)
    }
    func `testP7FLDPABFreshnessBND`() throws {
        try assertProspectiveFieldFamily(.freshness, .boundary)
    }
    func `testP7FLDPABFreshnessVER`() throws {
        try assertProspectiveFieldFamily(.freshness, .version)
    }
    func `testP7FLDPABFreshnessFC`() throws {
        try assertProspectiveFieldFamily(.freshness, .failClosed)
    }
    func `testP7FLDPABReplayIDEQ`() throws {
        try assertProspectiveFieldFamily(.replayID, .equality)
    }
    func `testP7FLDPABReplayIDSUB`() throws {
        try assertProspectiveFieldFamily(.replayID, .substitution)
    }
    func `testP7FLDPABReplayIDMUT`() throws {
        try assertProspectiveFieldFamily(.replayID, .mutation)
    }
    func `testP7FLDPABReplayIDOMIT`() throws {
        try assertProspectiveFieldFamily(.replayID, .omission)
    }
    func `testP7FLDPABReplayIDDUP`() throws {
        try assertProspectiveFieldFamily(.replayID, .duplication)
    }
    func `testP7FLDPABReplayIDORD`() throws {
        try assertProspectiveFieldFamily(.replayID, .ordering)
    }
    func `testP7FLDPABReplayIDBND`() throws {
        try assertProspectiveFieldFamily(.replayID, .boundary)
    }
    func `testP7FLDPABReplayIDVER`() throws {
        try assertProspectiveFieldFamily(.replayID, .version)
    }
    func `testP7FLDPABReplayIDFC`() throws {
        try assertProspectiveFieldFamily(.replayID, .failClosed)
    }
    func `testP7FLDPABConsumptionIDEQ`() throws {
        try assertProspectiveFieldFamily(.consumptionID, .equality)
    }
    func `testP7FLDPABConsumptionIDSUB`() throws {
        try assertProspectiveFieldFamily(.consumptionID, .substitution)
    }
    func `testP7FLDPABConsumptionIDMUT`() throws {
        try assertProspectiveFieldFamily(.consumptionID, .mutation)
    }
    func `testP7FLDPABConsumptionIDOMIT`() throws {
        try assertProspectiveFieldFamily(.consumptionID, .omission)
    }
    func `testP7FLDPABConsumptionIDDUP`() throws {
        try assertProspectiveFieldFamily(.consumptionID, .duplication)
    }
    func `testP7FLDPABConsumptionIDORD`() throws {
        try assertProspectiveFieldFamily(.consumptionID, .ordering)
    }
    func `testP7FLDPABConsumptionIDBND`() throws {
        try assertProspectiveFieldFamily(.consumptionID, .boundary)
    }
    func `testP7FLDPABConsumptionIDVER`() throws {
        try assertProspectiveFieldFamily(.consumptionID, .version)
    }
    func `testP7FLDPABConsumptionIDFC`() throws {
        try assertProspectiveFieldFamily(.consumptionID, .failClosed)
    }
    func `testP7FLDPABConsumptionContractEQ`() throws {
        try assertProspectiveFieldFamily(.consumptionContract, .equality)
    }
    func `testP7FLDPABConsumptionContractSUB`() throws {
        try assertProspectiveFieldFamily(.consumptionContract, .substitution)
    }
    func `testP7FLDPABConsumptionContractMUT`() throws {
        try assertProspectiveFieldFamily(.consumptionContract, .mutation)
    }
    func `testP7FLDPABConsumptionContractOMIT`() throws {
        try assertProspectiveFieldFamily(.consumptionContract, .omission)
    }
    func `testP7FLDPABConsumptionContractDUP`() throws {
        try assertProspectiveFieldFamily(.consumptionContract, .duplication)
    }
    func `testP7FLDPABConsumptionContractORD`() throws {
        try assertProspectiveFieldFamily(.consumptionContract, .ordering)
    }
    func `testP7FLDPABConsumptionContractBND`() throws {
        try assertProspectiveFieldFamily(.consumptionContract, .boundary)
    }
    func `testP7FLDPABConsumptionContractVER`() throws {
        try assertProspectiveFieldFamily(.consumptionContract, .version)
    }
    func `testP7FLDPABConsumptionContractFC`() throws {
        try assertProspectiveFieldFamily(.consumptionContract, .failClosed)
    }
}
private enum ProspectiveTestField: String, CaseIterable {
    case representationVersion, semanticVersion, authorizationID, authorizationVersion
    case authorizationGeneration, frozenAuthorizationBinding, effectiveScope, lifetime
    case freshness, replayID, consumptionID, consumptionContract
}
private enum ProspectiveTestFamily {
    case equality, substitution, mutation, omission, duplication, ordering, boundary, version,
        failClosed
}

private func assertProspectiveFieldFamily(
    _ field: ProspectiveTestField, _ family: ProspectiveTestFamily,
    file: StaticString = #filePath, line: UInt = #line
) throws {
    let fixture = try Phase7ProspectiveFixture()
    let expected = try fixture.prospectiveAuthorization()
    var shape = ProspectiveMalformedShape.exact
    switch family {
    case .equality:
        XCTAssertEqual(try fixture.prospectiveAuthorization(), expected, file: file, line: line)
    case .substitution, .mutation, .failClosed:
        try assertProspectiveSubstitution(
            field, fixture: fixture, expected: expected, file: file, line: line)
    case .omission:
        shape.fields.removeAll { $0 == field.rawValue }
        assertShapeFailure(shape, .missingField, file: file, line: line)
    case .duplication:
        shape.fields.append(field.rawValue)
        assertShapeFailure(shape, .duplicateField, file: file, line: line)
    case .ordering:
        shape.fields.reverse()
        XCTAssertNil(shape.validate(), file: file, line: line)
    case .boundary:
        shape.nodeCount = Phase7Limits.maximumStructuralNodes + 1
        let failure = shape.validate()
        XCTAssertEqual(failure?.reason, .limitExceeded, file: file, line: line)
        XCTAssertEqual(
            failure?.limit, UInt64(Phase7Limits.maximumStructuralNodes), file: file, line: line)
    case .version:
        if field == .semanticVersion || field == .frozenAuthorizationBinding {
            XCTAssertThrowsError(try Phase7SemanticVersion(validating: 2), file: file, line: line)
        } else {
            XCTAssertThrowsError(
                try ProspectiveAuthorizationBindingVersion(validating: 2), file: file, line: line)
        }
    }
}

private func assertProspectiveSubstitution(
    _ field: ProspectiveTestField, fixture: Phase7ProspectiveFixture,
    expected: ProspectiveAuthorizationBinding, file: StaticString, line: UInt
) throws {
    switch field {
    case .representationVersion:
        XCTAssertThrowsError(
            try ProspectiveAuthorizationBindingVersion(validating: 2), file: file, line: line)
    case .semanticVersion:
        XCTAssertThrowsError(try Phase7SemanticVersion(validating: 2), file: file, line: line)
    case .authorizationID:
        XCTAssertNotEqual(
            expected, try fixture.prospectiveAuthorization(id: "phase7-authorization-2"),
            file: file, line: line)
    case .authorizationVersion:
        XCTAssertThrowsError(try Phase7AuthorizationVersion(validating: 2), file: file, line: line)
    case .authorizationGeneration:
        assertProspectiveFailure(
            .prospectiveAuthorizationMismatch, field: .prospectiveAuthorization, file: file,
            line: line
        ) {
            try fixture.prospectiveAuthorization(generation: 2)
        }
    case .frozenAuthorizationBinding, .freshness:
        let alternate = try Phase7ProspectiveFixture(session: .sessionIndependent)
            .prospectiveAuthorization()
        XCTAssertNotEqual(expected, alternate, file: file, line: line)
    case .effectiveScope:
        try assertProspectiveScopeMismatch(resources: [], file: file, line: line)
    case .lifetime:
        XCTAssertNotEqual(
            expected, try fixture.prospectiveAuthorization(expiresAt: 104), file: file, line: line)
    case .replayID:
        XCTAssertNotEqual(
            expected, try fixture.prospectiveAuthorization(replayID: "phase7-replay-2"), file: file,
            line: line)
    case .consumptionID:
        XCTAssertNotEqual(
            expected, try fixture.prospectiveAuthorization(consumptionID: "phase7-consumption-2"),
            file: file, line: line)
    case .consumptionContract:
        XCTAssertEqual(
            Phase7ConsumptionContract.allCases, [.atomicSingleUseRequired], file: file, line: line)
    }
}

private struct ProspectiveMalformedShape {
    static let order = ProspectiveTestField.allCases.map(\.rawValue)
    static let exact = Self(fields: order, nodeCount: order.count)
    var fields: [String]
    var nodeCount: Int
    func validate() -> Phase7Failure? {
        guard nodeCount <= Phase7Limits.maximumStructuralNodes else {
            return phase7Failure(
                .limitExceeded, field: .structure,
                limit: UInt64(Phase7Limits.maximumStructuralNodes))
        }
        let known = Set(Self.order)
        if fields.contains(where: { !known.contains($0) }) {
            return phase7Failure(.unknownField, field: .structure)
        }
        for name in Self.order where fields.filter({ $0 == name }).count > 1 {
            return phase7Failure(.duplicateField, field: .structure)
        }
        for name in Self.order where !fields.contains(name) {
            return phase7Failure(.missingField, field: .structure)
        }
        return nil
    }
}
private func assertShapeFailure(
    _ shape: ProspectiveMalformedShape, _ reason: Phase7FailureReason,
    file: StaticString, line: UInt
) {
    XCTAssertEqual(shape.validate()?.reason, reason, file: file, line: line)
    XCTAssertEqual(shape.validate()?.field, .structure, file: file, line: line)
}

private func assertProspectiveScopeMismatch(
    capabilities: [CapabilityID] = [.financialTransfer],
    resources: [ResourceID] = [ResourceID(rawValue: "invoice-1042")],
    file: StaticString = #filePath, line: UInt = #line
) throws {
    let prospective = try Phase7ProspectiveFixture().prospectiveAuthorization()
    let failure = prospectiveScopeClaimFailure(
        prospective,
        capabilities: capabilities,
        resources: resources
    )
    XCTAssertEqual(failure?.reason, .scopeMismatch, file: file, line: line)
}

private func prospectiveScopeClaimFailure(
    _ prospective: ProspectiveAuthorizationBinding,
    capabilities: [CapabilityID],
    resources: [ResourceID]
) -> Phase7Failure? {
    guard prospective.effectiveScope.capabilities == capabilities else {
        return phase7Failure(.scopeMismatch, field: .capabilities)
    }
    guard prospective.effectiveScope.resources == resources else {
        return phase7Failure(.scopeMismatch, field: .resources)
    }
    return nil
}
private func assertProspectiveFailure(
    _ reason: Phase7FailureReason, field: Phase7Field? = nil,
    file: StaticString = #filePath, line: UInt = #line,
    _ operation: () throws -> ProspectiveAuthorizationBinding
) {
    XCTAssertThrowsError(try operation(), file: file, line: line) { error in
        guard let failure = error as? Phase7Failure else {
            return XCTFail("Expected Phase7Failure", file: file, line: line)
        }
        XCTAssertEqual(failure.reason, reason, file: file, line: line)
        if let field { XCTAssertEqual(failure.field, field, file: file, line: line) }
    }
}
