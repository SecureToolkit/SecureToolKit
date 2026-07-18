import SecureToolKitCore

struct Phase7VersionFixture: Sendable {
    let name: String
    let type: Any.Type
    let isSemantic: Bool
    let validate: @Sendable (UInt16) throws -> UInt16
}

let phase7VersionFixtures: [Phase7VersionFixture] = [
    .init(name: "semantic", type: Phase7SemanticVersion.self, isSemantic: true) {
        try Phase7SemanticVersion(validating: $0).generation
    },
    .init(name: "requirement", type: ConfirmationRequirementVersion.self, isSemantic: false) {
        try ConfirmationRequirementVersion(validating: $0).generation
    },
    .init(
        name: "prospective-authorization",
        type: ProspectiveAuthorizationBindingVersion.self,
        isSemantic: false
    ) { try ProspectiveAuthorizationBindingVersion(validating: $0).generation },
    .init(
        name: "presentation-facts",
        type: ConfirmationPresentationFactsVersion.self,
        isSemantic: false
    ) { try ConfirmationPresentationFactsVersion(validating: $0).generation },
    .init(
        name: "challenge-binding",
        type: ConfirmationChallengeBindingVersion.self,
        isSemantic: false
    ) { try ConfirmationChallengeBindingVersion(validating: $0).generation },
    .init(name: "challenge", type: ConfirmationChallengeVersion.self, isSemantic: false) {
        try ConfirmationChallengeVersion(validating: $0).generation
    },
    .init(
        name: "presentation-evidence",
        type: ConfirmationPresentationEvidenceVersion.self,
        isSemantic: false
    ) { try ConfirmationPresentationEvidenceVersion(validating: $0).generation },
    .init(
        name: "authority-evidence",
        type: ConfirmationAuthorityEvidenceVersion.self,
        isSemantic: false
    ) { try ConfirmationAuthorityEvidenceVersion(validating: $0).generation },
    .init(
        name: "artifact-binding",
        type: ConfirmationArtifactBindingVersion.self,
        isSemantic: false
    ) { try ConfirmationArtifactBindingVersion(validating: $0).generation },
    .init(name: "artifact", type: ConfirmationArtifactVersion.self, isSemantic: false) {
        try ConfirmationArtifactVersion(validating: $0).generation
    },
    .init(
        name: "confirmation-validation-context",
        type: ConfirmationValidationContextVersion.self,
        isSemantic: false
    ) { try ConfirmationValidationContextVersion(validating: $0).generation },
    .init(
        name: "eligibility",
        type: ConfirmedIssuanceEligibilityVersion.self,
        isSemantic: false
    ) { try ConfirmedIssuanceEligibilityVersion(validating: $0).generation },
    .init(
        name: "authorization-extension",
        type: Phase7AuthorizationExtensionVersion.self,
        isSemantic: false
    ) { try Phase7AuthorizationExtensionVersion(validating: $0).generation },
    .init(
        name: "authorization",
        type: Phase7AuthorizationVersion.self,
        isSemantic: false
    ) { try Phase7AuthorizationVersion(validating: $0).generation },
    .init(
        name: "authorization-consumption-binding",
        type: Phase7AuthorizationConsumptionBindingVersion.self,
        isSemantic: false
    ) { try Phase7AuthorizationConsumptionBindingVersion(validating: $0).generation },
    .init(
        name: "issuance-output",
        type: Phase7IssuanceOutputVersion.self,
        isSemantic: false
    ) { try Phase7IssuanceOutputVersion(validating: $0).generation },
    .init(
        name: "authorization-validation-context",
        type: Phase7AuthorizationValidationContextVersion.self,
        isSemantic: false
    ) { try Phase7AuthorizationValidationContextVersion(validating: $0).generation },
    .init(
        name: "authorization-reference",
        type: Phase7AuthorizationReferenceVersion.self,
        isSemantic: false
    ) { try Phase7AuthorizationReferenceVersion(validating: $0).generation },
    .init(
        name: "authorization-validation-result",
        type: Phase7AuthorizationValidationResultVersion.self,
        isSemantic: false
    ) { try Phase7AuthorizationValidationResultVersion(validating: $0).generation },
]

struct Phase7IdentifierFixture: Sendable {
    let name: String
    let field: Phase7Field
    let validate: @Sendable (String) throws -> String
}

let phase7IdentifierFixtures: [Phase7IdentifierFixture] = [
    .init(name: "challenge", field: .identifier) {
        try ConfirmationChallengeID(validating: $0).rawValue
    },
    .init(name: "confirmation", field: .identifier) {
        try ConfirmationID(validating: $0).rawValue
    },
    .init(name: "presentation-evidence", field: .identifier) {
        try ConfirmationPresentationEvidenceID(validating: $0).rawValue
    },
    .init(name: "authority-evidence", field: .identifier) {
        try ConfirmationAuthorityEvidenceID(validating: $0).rawValue
    },
    .init(name: "authorization", field: .identifier) {
        try Phase7AuthorizationID(validating: $0).rawValue
    },
    .init(name: "replay", field: .replayIdentity) {
        try Phase7ReplayID(validating: $0).rawValue
    },
    .init(name: "consumption", field: .consumptionIdentity) {
        try Phase7ConsumptionID(validating: $0).rawValue
    },
]

struct MalformedPhase7FailureDraft {
    var reasons: [Phase7FailureReason]
    var fields: [Phase7Field]
    var limits: [UInt64]

    func construct() -> Result<Phase7Failure, Phase7Failure> {
        if reasons.count > 1 || fields.count > 1 || limits.count > 1 {
            return .failure(Phase7Failure(reason: .duplicateField, field: .structure)!)
        }
        guard let reason = reasons.first else {
            return .failure(Phase7Failure(reason: .missingField, field: .structure)!)
        }
        guard
            let failure = Phase7Failure(
                reason: reason,
                field: fields.first,
                limit: limits.first
            )
        else {
            return .failure(Phase7Failure(reason: .unknownField, field: .structure)!)
        }
        return .success(failure)
    }
}

func phase7Failure(
    _ reason: Phase7FailureReason,
    field: Phase7Field? = nil,
    limit: UInt64? = nil
) -> Phase7Failure {
    Phase7Failure(reason: reason, field: field, limit: limit)!
}
