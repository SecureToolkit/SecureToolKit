import SecureToolKitCore
import XCTest

final class ConfirmationRequirementTests: XCTestCase {
    func `testP7POS001ConfirmationOutcomeDerivesExactRequirement`() throws {
        let decision = try phase7ConfirmationDecision()
        let requirement = try ConfirmationRequirement.derive(from: decision)

        XCTAssertEqual(requirement.representationVersion, .v1)
        XCTAssertEqual(requirement.semanticVersion, .v1)
        XCTAssertEqual(requirement.kind, .humanConfirmationRequired)
        XCTAssertEqual(requirement.policyDecision, decision)
    }

    func `testP7POS002ObligatedAllowDerivesExactRequirement`() throws {
        let decision = try phase7ObligatedAllowDecision()
        let requirement = try ConfirmationRequirement.derive(from: decision)

        XCTAssertEqual(requirement.kind, .humanConfirmationRequired)
        XCTAssertEqual(requirement.policyDecision, decision)
        XCTAssertEqual(requirement.policyDecision.outcome, .allow)
    }

    func `testP7TRIGGER001ConfirmationOutcomeDerives`() throws {
        XCTAssertNoThrow(try ConfirmationRequirement.derive(from: phase7ConfirmationDecision()))
    }

    func `testP7TRIGGER002AllowWithConfirmationObligationDerives`() throws {
        XCTAssertNoThrow(try ConfirmationRequirement.derive(from: phase7ObligatedAllowDecision()))
    }

    func `testP7TRIGGER003TriggerPathsShareKindAndVersionsButRetainDistinctDecisions`() throws {
        let outcomeRequirement = try ConfirmationRequirement.derive(
            from: phase7ConfirmationDecision())
        let obligationRequirement = try ConfirmationRequirement.derive(
            from: phase7ObligatedAllowDecision())

        XCTAssertEqual(outcomeRequirement.kind, obligationRequirement.kind)
        XCTAssertEqual(
            outcomeRequirement.representationVersion,
            obligationRequirement.representationVersion
        )
        XCTAssertEqual(outcomeRequirement.semanticVersion, obligationRequirement.semanticVersion)
        XCTAssertNotEqual(outcomeRequirement.policyDecision, obligationRequirement.policyDecision)
    }

    func `testP7TRIGGER004DenyIsIneligible`() throws {
        let decision = try phase5Decision(rules: [phase5Rule(effect: .deny)])
        assertRequirementFailure(.decisionIneligible, field: .policy) {
            try ConfirmationRequirement.derive(from: decision)
        }
    }

    func `testP7TRIGGER005OrdinaryAllowIsIneligible`() throws {
        assertRequirementFailure(.decisionIneligible, field: .policy) {
            try ConfirmationRequirement.derive(from: phase5Decision())
        }
    }

    func `testP7TRIGGER006IndeterminateEvaluationProducesNoSuccessor`() throws {
        let missingDelegation = try DelegationID(validating: "missing-delegation")
        let decision = try phase5Decision(rules: [
            phase5Rule(condition: .predicate(.exactDelegationID(missingDelegation)))
        ])
        XCTAssertEqual(decision.outcome, .deny)
        XCTAssertTrue(decision.reasons.contains(.conditionIndeterminate))
        assertRequirementFailure(.decisionIneligible, field: .policy) {
            try ConfirmationRequirement.derive(from: decision)
        }
    }

    func `testP7TRIGGER007OriginalDecisionSubstitutionIsAnExactMismatch`() throws {
        let original = try phase7ConfirmationDecision()
        let requirement = try ConfirmationRequirement.derive(from: original)
        let substituted = try phase7ObligatedAllowDecision()

        XCTAssertEqual(
            exactRequirementDecisionFailure(requirement, expected: substituted),
            phase7Failure(.policyMismatch, field: .policy)
        )
        XCTAssertEqual(requirement.policyDecision, original)
    }

    func `testP7TRIGGER008SynthesizedAllowCannotReplaceConfirmationDecision`() throws {
        let original = try phase7ConfirmationDecision()
        let requirement = try ConfirmationRequirement.derive(from: original)
        let synthesizedAllow = try phase5Decision()

        XCTAssertEqual(
            exactRequirementDecisionFailure(requirement, expected: synthesizedAllow),
            phase7Failure(.policyMismatch, field: .policy)
        )
        assertRequirementFailure(.decisionIneligible, field: .policy) {
            try ConfirmationRequirement.derive(from: synthesizedAllow)
        }
    }

    func `testP7TRIGGER009ObligationRemovalAndDuplicationFailClosed`() throws {
        assertRequirementFailure(.decisionIneligible, field: .policy) {
            try ConfirmationRequirement.derive(from: phase5Decision())
        }
        assertPolicyPublicationError(.duplicateObligation) {
            _ = try phase5Rule(obligations: [.requireConfirmation, .requireConfirmation])
        }
    }

    func `testP7TRIGGER010AdditionalSupportedObligationRemainsExact`() throws {
        let decision = try phase7ObligatedAllowDecision(additionalObligations: [
            .maximumEvaluationAgeSeconds(60), .requireSingleUseAuthorization,
        ])
        let requirement = try ConfirmationRequirement.derive(from: decision)

        XCTAssertEqual(requirement.policyDecision, decision)
        XCTAssertEqual(
            requirement.policyDecision.obligations,
            [
                .requireConfirmation, .maximumEvaluationAgeSeconds(60),
                .requireSingleUseAuthorization,
            ]
        )
    }

    func `testP7TRIGGER011UnsupportedAuditObligationRemainsExact`() throws {
        let decision = try phase7ObligatedAllowDecision(additionalObligations: [.requireAuditEvent])
        let requirement = try ConfirmationRequirement.derive(from: decision)

        XCTAssertEqual(requirement.policyDecision, decision)
        XCTAssertEqual(
            requirement.policyDecision.obligations,
            [.requireConfirmation, .requireAuditEvent]
        )
    }

    func `testModelCannotChooseControlledRequirementFields`() throws {
        let decision = try phase7ConfirmationDecision()
        let first = try ConfirmationRequirement.derive(from: decision)
        let second = try ConfirmationRequirement.derive(from: decision)

        XCTAssertEqual(first, second)
        XCTAssertEqual(first.representationVersion, .v1)
        XCTAssertEqual(first.semanticVersion, .v1)
        XCTAssertEqual(first.kind, .humanConfirmationRequired)
    }

    func `testRequirementIsImmutableSendableEvidenceOnly`() throws {
        func requireSendable<T: Sendable>(_: T) {}
        let requirement = try ConfirmationRequirement.derive(from: phase7ConfirmationDecision())
        requireSendable(requirement)
        XCTAssertEqual(Mirror(reflecting: requirement).children.count, 4)
    }

    func `testDenyAndIndeterminatePathsProduceNoPartialRequirement`() throws {
        let deny = try phase5Decision(rules: [phase5Rule(effect: .deny)])
        let indeterminate = try phase5Decision(rules: [
            phase5Rule(
                condition: .predicate(
                    .exactDelegationID(try DelegationID(validating: "absent-delegation"))))
        ])
        for decision in [deny, indeterminate] {
            assertRequirementFailure(.decisionIneligible, field: .policy) {
                try ConfirmationRequirement.derive(from: decision)
            }
        }
    }

    func `testOriginalDecisionMutationCannotAlterExistingRequirement`() throws {
        let original = try phase7ObligatedAllowDecision()
        let requirement = try ConfirmationRequirement.derive(from: original)
        let alternate = try phase7ObligatedAllowDecision(additionalObligations: [
            .requireSingleUseAuthorization
        ])

        XCTAssertNotEqual(original, alternate)
        XCTAssertEqual(requirement.policyDecision, original)
        XCTAssertNotEqual(requirement.policyDecision, alternate)
    }

    func `testUnsupportedObligationContinuityDoesNotSatisfyIt`() throws {
        let decision = try phase7ObligatedAllowDecision(additionalObligations: [.requireAuditEvent])
        let requirement = try ConfirmationRequirement.derive(from: decision)

        XCTAssertTrue(requirement.policyDecision.obligations.contains(.requireAuditEvent))
        XCTAssertEqual(requirement.policyDecision, decision)
    }

    func `testDecisionIneligibleFailureDoesNotLeakDecisionContent`() throws {
        let decision = try phase5Decision()
        XCTAssertThrowsError(try ConfirmationRequirement.derive(from: decision)) { error in
            guard let failure = error as? Phase7Failure else {
                return XCTFail("Expected Phase7Failure")
            }
            let description = String(describing: failure)
            XCTAssertEqual(failure.reason, .decisionIneligible)
            XCTAssertEqual(failure.field, .policy)
            XCTAssertNil(failure.limit)
            XCTAssertFalse(description.contains(decision.id.rawValue))
            XCTAssertFalse(description.contains("invoice-1042"))
            XCTAssertFalse(description.contains("financialTransfer"))
        }
    }

    func `testP7FLDREQRepresentationVersionEQ`() throws {
        try assertRequirementFieldFamily(.representationVersion, .equality)
    }

    func `testP7FLDREQRepresentationVersionSUB`() throws {
        try assertRequirementFieldFamily(.representationVersion, .substitution)
    }

    func `testP7FLDREQRepresentationVersionMUT`() throws {
        try assertRequirementFieldFamily(.representationVersion, .mutation)
    }

    func `testP7FLDREQRepresentationVersionOMIT`() throws {
        try assertRequirementFieldFamily(.representationVersion, .omission)
    }

    func `testP7FLDREQRepresentationVersionDUP`() throws {
        try assertRequirementFieldFamily(.representationVersion, .duplication)
    }

    func `testP7FLDREQRepresentationVersionORD`() throws {
        try assertRequirementFieldFamily(.representationVersion, .ordering)
    }

    func `testP7FLDREQRepresentationVersionBND`() throws {
        try assertRequirementFieldFamily(.representationVersion, .boundary)
    }

    func `testP7FLDREQRepresentationVersionVER`() throws {
        try assertRequirementFieldFamily(.representationVersion, .version)
    }

    func `testP7FLDREQRepresentationVersionFC`() throws {
        try assertRequirementFieldFamily(.representationVersion, .failClosed)
    }

    func `testP7FLDREQSemanticVersionEQ`() throws {
        try assertRequirementFieldFamily(.semanticVersion, .equality)
    }

    func `testP7FLDREQSemanticVersionSUB`() throws {
        try assertRequirementFieldFamily(.semanticVersion, .substitution)
    }

    func `testP7FLDREQSemanticVersionMUT`() throws {
        try assertRequirementFieldFamily(.semanticVersion, .mutation)
    }

    func `testP7FLDREQSemanticVersionOMIT`() throws {
        try assertRequirementFieldFamily(.semanticVersion, .omission)
    }

    func `testP7FLDREQSemanticVersionDUP`() throws {
        try assertRequirementFieldFamily(.semanticVersion, .duplication)
    }

    func `testP7FLDREQSemanticVersionORD`() throws {
        try assertRequirementFieldFamily(.semanticVersion, .ordering)
    }

    func `testP7FLDREQSemanticVersionBND`() throws {
        try assertRequirementFieldFamily(.semanticVersion, .boundary)
    }

    func `testP7FLDREQSemanticVersionVER`() throws {
        try assertRequirementFieldFamily(.semanticVersion, .version)
    }

    func `testP7FLDREQSemanticVersionFC`() throws {
        try assertRequirementFieldFamily(.semanticVersion, .failClosed)
    }

    func `testP7FLDREQKindEQ`() throws {
        try assertRequirementFieldFamily(.kind, .equality)
    }

    func `testP7FLDREQKindSUB`() throws {
        try assertRequirementFieldFamily(.kind, .substitution)
    }

    func `testP7FLDREQKindMUT`() throws {
        try assertRequirementFieldFamily(.kind, .mutation)
    }

    func `testP7FLDREQKindOMIT`() throws {
        try assertRequirementFieldFamily(.kind, .omission)
    }

    func `testP7FLDREQKindDUP`() throws {
        try assertRequirementFieldFamily(.kind, .duplication)
    }

    func `testP7FLDREQKindORD`() throws {
        try assertRequirementFieldFamily(.kind, .ordering)
    }

    func `testP7FLDREQKindBND`() throws {
        try assertRequirementFieldFamily(.kind, .boundary)
    }

    func `testP7FLDREQKindVER`() throws {
        try assertRequirementFieldFamily(.kind, .version)
    }

    func `testP7FLDREQKindFC`() throws {
        try assertRequirementFieldFamily(.kind, .failClosed)
    }

    func `testP7FLDREQPolicyDecisionEQ`() throws {
        try assertRequirementFieldFamily(.policyDecision, .equality)
    }

    func `testP7FLDREQPolicyDecisionSUB`() throws {
        try assertRequirementFieldFamily(.policyDecision, .substitution)
    }

    func `testP7FLDREQPolicyDecisionMUT`() throws {
        try assertRequirementFieldFamily(.policyDecision, .mutation)
    }

    func `testP7FLDREQPolicyDecisionOMIT`() throws {
        try assertRequirementFieldFamily(.policyDecision, .omission)
    }

    func `testP7FLDREQPolicyDecisionDUP`() throws {
        try assertRequirementFieldFamily(.policyDecision, .duplication)
    }

    func `testP7FLDREQPolicyDecisionORD`() throws {
        try assertRequirementFieldFamily(.policyDecision, .ordering)
    }

    func `testP7FLDREQPolicyDecisionBND`() throws {
        try assertRequirementFieldFamily(.policyDecision, .boundary)
    }

    func `testP7FLDREQPolicyDecisionVER`() throws {
        try assertRequirementFieldFamily(.policyDecision, .version)
    }

    func `testP7FLDREQPolicyDecisionFC`() throws {
        try assertRequirementFieldFamily(.policyDecision, .failClosed)
    }
}

private enum RequirementTestField: String {
    case representationVersion
    case semanticVersion
    case kind
    case policyDecision
}

private enum RequirementTestFamily {
    case equality
    case substitution
    case mutation
    case omission
    case duplication
    case ordering
    case boundary
    case version
    case failClosed
}

private func assertRequirementFieldFamily(
    _ field: RequirementTestField,
    _ family: RequirementTestFamily,
    file: StaticString = #filePath,
    line: UInt = #line
) throws {
    let decision = try phase7ConfirmationDecision()
    let expected = try ConfirmationRequirement.derive(from: decision)
    var draft = MalformedConfirmationRequirementDraft.exact(decision: decision)

    switch family {
    case .equality:
        assertRequirementSuccess(draft.construct(), equals: expected, file: file, line: line)
    case .substitution:
        try replaceRequirementField(field, in: &draft, mutation: false)
        assertRequirementRejected(draft.construct(), file: file, line: line)
    case .mutation:
        try replaceRequirementField(field, in: &draft, mutation: true)
        assertRequirementRejected(draft.construct(), file: file, line: line)
    case .omission:
        draft.occurrences.removeAll { $0.name == field.rawValue }
        assertRequirementFailure(
            draft.construct(), .missingField, field: .structure, file: file, line: line)
    case .duplication:
        let duplicate = draft.occurrences.first { $0.name == field.rawValue }!
        draft.occurrences.append(duplicate)
        assertRequirementFailure(
            draft.construct(), .duplicateField, field: .structure, file: file, line: line)
    case .ordering:
        draft.occurrences.reverse()
        assertRequirementSuccess(draft.construct(), equals: expected, file: file, line: line)
    case .boundary:
        let duplicate = draft.occurrences.first { $0.name == field.rawValue }!
        draft.occurrences.append(
            contentsOf: repeatElement(
                duplicate,
                count: Phase7Limits.maximumStructuralNodes - draft.occurrences.count + 1
            ))
        assertRequirementFailure(
            draft.construct(),
            .limitExceeded,
            field: .structure,
            limit: UInt64(Phase7Limits.maximumStructuralNodes),
            file: file,
            line: line
        )
    case .version:
        let versionField: RequirementTestField =
            field == .semanticVersion || field == .policyDecision
            ? .semanticVersion : .representationVersion
        try replaceRequirementField(versionField, in: &draft, mutation: false)
        let reason: Phase7FailureReason =
            versionField == .semanticVersion
            ? .unsupportedSemanticVersion : .unsupportedRepresentationVersion
        let safeField: Phase7Field =
            versionField == .semanticVersion ? .semanticVersion : .representationVersion
        assertRequirementFailure(
            draft.construct(), reason, field: safeField, file: file, line: line)
    case .failClosed:
        try replaceRequirementField(field, in: &draft, mutation: true)
        assertRequirementRejected(draft.construct(), file: file, line: line)
    }
}

private func replaceRequirementField(
    _ field: RequirementTestField,
    in draft: inout MalformedConfirmationRequirementDraft,
    mutation: Bool
) throws {
    let value: ConfirmationRequirementDraftValue
    switch field {
    case .representationVersion:
        value = .representationVersion(mutation ? 0 : 2)
    case .semanticVersion:
        value = .semanticVersion(mutation ? 0 : 2)
    case .kind:
        value = .kind(nil)
    case .policyDecision:
        value = .policyDecision(
            mutation
                ? try phase5Decision(rules: [phase5Rule(effect: .deny)])
                : try phase5Decision()
        )
    }
    let index = draft.occurrences.firstIndex { $0.name == field.rawValue }!
    draft.occurrences[index] = .init(name: field.rawValue, value: value)
}

private func assertRequirementSuccess(
    _ result: Result<ConfirmationRequirement, Phase7Failure>,
    equals expected: ConfirmationRequirement,
    file: StaticString,
    line: UInt
) {
    switch result {
    case .success(let requirement):
        XCTAssertEqual(requirement, expected, file: file, line: line)
    case .failure(let failure):
        XCTFail("Unexpected failure: \(failure)", file: file, line: line)
    }
}

private func assertRequirementRejected(
    _ result: Result<ConfirmationRequirement, Phase7Failure>,
    file: StaticString,
    line: UInt
) {
    if case .success = result {
        XCTFail("Malformed draft produced a controlled Requirement", file: file, line: line)
    }
}

private func assertRequirementFailure(
    _ result: Result<ConfirmationRequirement, Phase7Failure>,
    _ reason: Phase7FailureReason,
    field: Phase7Field,
    limit: UInt64? = nil,
    file: StaticString,
    line: UInt
) {
    let failure = phase7RequirementFailure(result)
    XCTAssertEqual(failure.reason, reason, file: file, line: line)
    XCTAssertEqual(failure.field, field, file: file, line: line)
    XCTAssertEqual(failure.limit, limit, file: file, line: line)
}

private func assertRequirementFailure(
    _ reason: Phase7FailureReason,
    field: Phase7Field,
    file: StaticString = #filePath,
    line: UInt = #line,
    _ operation: () throws -> ConfirmationRequirement
) {
    XCTAssertThrowsError(try operation(), file: file, line: line) { error in
        guard let failure = error as? Phase7Failure else {
            return XCTFail("Expected Phase7Failure", file: file, line: line)
        }
        XCTAssertEqual(failure.reason, reason, file: file, line: line)
        XCTAssertEqual(failure.field, field, file: file, line: line)
        XCTAssertNil(failure.limit, file: file, line: line)
    }
}

private func exactRequirementDecisionFailure(
    _ requirement: ConfirmationRequirement,
    expected: PolicyDecision
) -> Phase7Failure? {
    requirement.policyDecision == expected
        ? nil : phase7Failure(.policyMismatch, field: .policy)
}
