import SecureToolKitCore
import XCTest

let phase4Subject = SubjectID(rawValue: "subject-1")
let phase4Tenant = TenantID(rawValue: "tenant-1")
let phase4Session = SessionID(rawValue: "session-1")
let phase4HostCapabilityBoundary = HostCapabilityBoundary()

func phase4Time(_ value: UInt64 = 100) throws -> EpochSeconds {
    try EpochSeconds(value)
}

func phase4Validity(
    issuedAt: UInt64 = 90,
    notBefore: UInt64 = 90,
    expiresAt: UInt64 = 110
) throws -> ValidityWindow {
    try ValidityWindow(
        issuedAt: phase4Time(issuedAt),
        notBefore: phase4Time(notBefore),
        expiresAt: phase4Time(expiresAt)
    )
}

func phase4Scope(
    subject: SubjectID = phase4Subject,
    tenant: TenantID = phase4Tenant,
    session: SecuritySessionBinding = .session(phase4Session)
) -> HostAttestationScope {
    HostAttestationScope(
        subjectID: subject,
        tenantID: tenant,
        sessionBinding: session
    )
}

func phase4Authority(
    capabilityBoundary: HostCapabilityBoundary = phase4HostCapabilityBoundary,
    scope: HostAuthorityScope? = nil,
    roles: [HostAttestationRole] = [
        .authenticationAuthority,
        .intentCaptureAuthority,
        .provenanceAuthority,
        .influenceCollector,
        .delegationAuthority,
        .policyAdministrationAuthority,
    ]
) throws -> HostAuthority {
    try HostAuthorityValidator.validate(
        HostAuthorityClaim(
            id: HostAuthorityID(validating: "host-authority"),
            roles: roles,
            scope: try scope
                ?? HostAuthorityScope(
                    capabilities: [.financialTransfer],
                    resources: [ResourceID(rawValue: "invoice-1042")]
                )
        ),
        capabilityBoundary: capabilityBoundary
    )
}

func phase4RawAttestation(
    id: String,
    role: HostAttestationRole,
    fact: HostAttestationFact,
    scope: HostAttestationScope = phase4Scope(),
    validity: ValidityWindow? = nil,
    issuer: String = "host-authority"
) throws -> HostAttestationClaim {
    try HostAttestationClaim(
        id: HostAttestationID(validating: id),
        issuerID: HostAuthorityID(validating: issuer),
        role: role,
        scope: scope,
        validity: validity ?? phase4Validity(),
        fact: fact
    )
}

func phase4ContextBinding(
    id: String = "context-1",
    assurance: AuthenticationAssurance = .multiFactor,
    methods: [AuthenticationMethod] = [.possessionFactor, .knowledgeFactor],
    delegationID: DelegationID? = nil,
    validity: ValidityWindow? = nil
) throws -> SecurityContextAttestationBinding {
    try SecurityContextClaim(
        id: ContextID(validating: id),
        version: .v1,
        subjectID: phase4Subject,
        tenantID: phase4Tenant,
        sessionBinding: .session(phase4Session),
        assurance: assurance,
        authenticationMethods: methods,
        delegationID: delegationID,
        validity: validity ?? phase4Validity(),
        authenticationAttestationID: HostAttestationID(validating: "fixture-attestation")
    ).attestationBinding
}

func phase4IntentBinding(
    id: String = "intent-1",
    target: IntentTarget? = nil,
    session: SecuritySessionBinding = .session(phase4Session),
    capabilities: [CapabilityID] = [.financialTransfer],
    resources: [ResourceID] = [ResourceID(rawValue: "invoice-1042")],
    validity: ValidityWindow? = nil
) throws -> UserIntentAttestationBinding {
    try UserIntentClaim(
        id: IntentID(rawValue: id),
        version: .v1,
        subjectID: phase4Subject,
        tenantID: phase4Tenant,
        sessionBinding: session,
        scope: IntentScope(
            target: try target ?? .exactRequest(makeCanonicalPhase3Request()),
            capabilityScope: IntentCapabilityScope(capabilities: capabilities),
            resourceScope: IntentResourceScope(resources: resources)
        ),
        validity: validity ?? phase4Validity(),
        renewalGeneration: IntentRenewalGeneration(1),
        attestationID: HostAttestationID(validating: "fixture-attestation")
    ).attestationBinding
}

func phase4ValidatedAttestations(
    authority: HostAuthority? = nil,
    capabilityBoundary: HostCapabilityBoundary = phase4HostCapabilityBoundary,
    scope: HostAttestationScope = phase4Scope(),
    validity: ValidityWindow? = nil,
    contextBinding: SecurityContextAttestationBinding? = nil,
    intentBinding: UserIntentAttestationBinding? = nil,
    provenanceBinding: ProvenanceAttestationBinding? = nil,
    collectionBinding: InfluenceCollectionAttestationBinding? = nil,
    includeProvenance: Bool = true,
    includeCollection: Bool = true,
    includeDelegation: Bool = false,
    evaluationTime: EpochSeconds? = nil
) throws -> [ValidatedHostAttestation] {
    let resolvedAuthority = try authority ?? phase4Authority()
    let resolvedValidity = try validity ?? phase4Validity()
    let resolvedContextBinding =
        try contextBinding
        ?? SecurityContextClaim(
            id: ContextID(validating: "context-1"),
            version: .v1,
            subjectID: scope.subjectID,
            tenantID: scope.tenantID,
            sessionBinding: scope.sessionBinding,
            assurance: .multiFactor,
            authenticationMethods: [.possessionFactor, .knowledgeFactor],
            delegationID: nil,
            validity: resolvedValidity,
            authenticationAttestationID: HostAttestationID(
                validating: "attestation-context"
            )
        ).attestationBinding
    let resolvedIntentBinding =
        try intentBinding
        ?? UserIntentClaim(
            id: IntentID(rawValue: "intent-1"),
            version: .v1,
            subjectID: scope.subjectID,
            tenantID: scope.tenantID,
            sessionBinding: scope.sessionBinding,
            scope: IntentScope(
                target: .exactRequest(makeCanonicalPhase3Request()),
                capabilityScope: IntentCapabilityScope(capabilities: [.financialTransfer]),
                resourceScope: IntentResourceScope(resources: [
                    ResourceID(rawValue: "invoice-1042")
                ])
            ),
            validity: resolvedValidity,
            renewalGeneration: IntentRenewalGeneration(1),
            attestationID: HostAttestationID(validating: "attestation-intent"),
            displaySummary: "Submit invoice 1042"
        ).attestationBinding
    let resolvedProvenanceBinding =
        try provenanceBinding
        ?? ProvenanceClaim(
            id: ProvenanceID(validating: "provenance-1"),
            source: .retrievedWebContent,
            evidenceReferenceID: EvidenceReferenceID(validating: "evidence-1"),
            transformations: [.extracted],
            attestationID: HostAttestationID(validating: "attestation-provenance")
        ).attestationBinding
    let resolvedCollectionBinding =
        try collectionBinding
        ?? InfluenceCollectionAttestationBinding(
            boundaryID: CollectionBoundaryID(validating: "collector-main"),
            influenceIDs: [
                InfluenceID(validating: "influence-user"),
                InfluenceID(validating: "influence-document"),
            ]
        )
    var claims = [
        try phase4RawAttestation(
            id: "attestation-context",
            role: .authenticationAuthority,
            fact: .securityContext(resolvedContextBinding),
            scope: scope,
            validity: validity
        ),
        try phase4RawAttestation(
            id: "attestation-intent",
            role: .intentCaptureAuthority,
            fact: .userIntent(resolvedIntentBinding),
            scope: scope,
            validity: validity
        ),
    ]
    if includeProvenance {
        claims.append(
            try phase4RawAttestation(
                id: "attestation-provenance",
                role: .provenanceAuthority,
                fact: .provenance(resolvedProvenanceBinding),
                scope: scope,
                validity: validity
            )
        )
    }
    if includeCollection {
        claims.append(
            try phase4RawAttestation(
                id: "attestation-collection",
                role: .influenceCollector,
                fact: .influenceCollection(resolvedCollectionBinding),
                scope: scope,
                validity: validity
            )
        )
    }
    if includeDelegation {
        claims.append(
            try phase4RawAttestation(
                id: "attestation-delegation",
                role: .delegationAuthority,
                fact: .delegation(DelegationID(validating: "delegation-1")),
                scope: scope,
                validity: validity
            )
        )
    }
    return try HostAttestationValidator.validate(
        claims,
        authority: resolvedAuthority,
        capabilityBoundary: capabilityBoundary,
        evaluationTime: evaluationTime ?? phase4Time()
    )
}

func phase4SecurityContext(
    subject: SubjectID = phase4Subject,
    tenant: TenantID = phase4Tenant,
    session: SecuritySessionBinding = .session(phase4Session),
    assurance: AuthenticationAssurance = .multiFactor,
    methods: [AuthenticationMethod] = [.possessionFactor, .knowledgeFactor],
    delegationID: DelegationID? = nil,
    validity: ValidityWindow? = nil,
    attestations: [ValidatedHostAttestation]? = nil,
    evaluationTime: EpochSeconds? = nil
) throws -> SecurityContext {
    let scope = phase4Scope(subject: subject, tenant: tenant, session: session)
    let resolvedTime = try evaluationTime ?? phase4Time()
    let claim = try SecurityContextClaim(
        id: ContextID(validating: "context-1"),
        version: .v1,
        subjectID: subject,
        tenantID: tenant,
        sessionBinding: session,
        assurance: assurance,
        authenticationMethods: methods,
        delegationID: delegationID,
        validity: validity ?? phase4Validity(),
        authenticationAttestationID: HostAttestationID(validating: "attestation-context")
    )
    let resolvedAttestations =
        try attestations
        ?? phase4ValidatedAttestations(
            scope: scope,
            validity: validity,
            contextBinding: claim.attestationBinding,
            includeDelegation: delegationID != nil,
            evaluationTime: resolvedTime
        )
    return try SecurityContextValidator.validate(
        claim,
        attestations: resolvedAttestations,
        evaluationTime: resolvedTime
    )
}

func phase4Intent(
    target: IntentTarget,
    lookup: ToolLookupResult,
    subject: SubjectID = phase4Subject,
    tenant: TenantID = phase4Tenant,
    session: SecuritySessionBinding = .session(phase4Session),
    capabilities: [CapabilityID] = [.financialTransfer],
    resources: [ResourceID] = [ResourceID(rawValue: "invoice-1042")],
    renewal: UInt64 = 1,
    validity: ValidityWindow? = nil,
    attestations: [ValidatedHostAttestation]? = nil,
    evaluationTime: EpochSeconds? = nil
) throws -> UserIntentEnvelope {
    let scope = phase4Scope(subject: subject, tenant: tenant, session: session)
    let resolvedTime = try evaluationTime ?? phase4Time()
    let claim = try UserIntentClaim(
        id: IntentID(rawValue: "intent-1"),
        version: .v1,
        subjectID: subject,
        tenantID: tenant,
        sessionBinding: session,
        scope: IntentScope(
            target: target,
            capabilityScope: IntentCapabilityScope(capabilities: capabilities),
            resourceScope: IntentResourceScope(resources: resources)
        ),
        validity: validity ?? phase4Validity(),
        renewalGeneration: IntentRenewalGeneration(renewal),
        attestationID: HostAttestationID(validating: "attestation-intent"),
        displaySummary: "Submit invoice 1042"
    )
    let resolvedAttestations =
        try attestations
        ?? phase4ValidatedAttestations(
            scope: scope,
            validity: validity,
            intentBinding: claim.attestationBinding,
            evaluationTime: resolvedTime
        )
    return try UserIntentValidator.validate(
        claim,
        lookup: lookup,
        attestations: resolvedAttestations,
        evaluationTime: resolvedTime
    )
}

func phase4Provenance(
    claims: [ProvenanceClaim]? = nil,
    proposalAssessment: ProposalAssessmentReference? = nil,
    influenceCollectionIDs: [CollectionBoundaryID]? = nil,
    capabilityBoundary: HostCapabilityBoundary = phase4HostCapabilityBoundary,
    scope: HostAttestationScope = phase4Scope(),
    attestations: [ValidatedHostAttestation]? = nil,
    evaluationTime: EpochSeconds? = nil
) throws -> ValidatedProvenanceSet {
    let resolvedClaims =
        try claims ?? [
            ProvenanceClaim(
                id: ProvenanceID(validating: "provenance-1"),
                source: .retrievedWebContent,
                evidenceReferenceID: EvidenceReferenceID(validating: "evidence-1"),
                transformations: [.extracted],
                attestationID: HostAttestationID(validating: "attestation-provenance")
            )
        ]
    let resolvedTime = try evaluationTime ?? phase4Time()
    let resolvedAssessment =
        try proposalAssessment
        ?? makePhase3ProposalAssessment(
            proposal: makePhase3Proposal(arguments: makePhase3Arguments()),
            provenanceIDs: resolvedClaims.map(\.id),
            influenceCollectionIDs: influenceCollectionIDs
                ?? [CollectionBoundaryID(validating: "collector-main")],
            capabilityBoundary: capabilityBoundary
        )
    let attestedClaim = resolvedClaims.first { claim in
        claim.attestationID?.rawValue == "attestation-provenance"
    }
    return try ProvenanceValidator.validate(
        resolvedClaims,
        proposalAssessment: resolvedAssessment,
        hostCapabilityBoundary: capabilityBoundary,
        scope: scope,
        attestations: attestations
            ?? phase4ValidatedAttestations(
                scope: scope,
                provenanceBinding: attestedClaim?.attestationBinding,
                evaluationTime: resolvedTime
            ),
        evaluationTime: resolvedTime
    )
}

func phase4Influences(
    claims: [InfluenceClaim]? = nil,
    collections: [InfluenceCollectionClaim]? = nil,
    provenance: ValidatedProvenanceSet,
    proposalAssessment: ProposalAssessmentReference? = nil,
    capabilityBoundary: HostCapabilityBoundary = phase4HostCapabilityBoundary,
    scope: HostAttestationScope = phase4Scope(),
    attestations: [ValidatedHostAttestation]? = nil,
    evaluationTime: EpochSeconds? = nil
) throws -> ValidatedInfluenceSet {
    let boundary = try CollectionBoundaryID(validating: "collector-main")
    let resolvedClaims =
        try claims ?? [
            InfluenceClaim(
                id: InfluenceID(validating: "influence-user"),
                kind: .userPrompt,
                evidenceReferenceID: EvidenceReferenceID(validating: "prompt-reference"),
                provenanceID: nil,
                parentIDs: [],
                collectionBoundaryID: boundary
            ),
            InfluenceClaim(
                id: InfluenceID(validating: "influence-document"),
                kind: .document,
                evidenceReferenceID: EvidenceReferenceID(validating: "document-reference"),
                provenanceID: ProvenanceID(validating: "provenance-1"),
                parentIDs: [InfluenceID(validating: "influence-user")],
                collectionBoundaryID: boundary
            ),
        ]
    let resolvedCollections =
        try collections ?? [
            InfluenceCollectionClaim(
                boundaryID: boundary,
                completeness: .complete(
                    attestationID: HostAttestationID(validating: "attestation-collection")
                )
            )
        ]
    let resolvedTime = try evaluationTime ?? phase4Time()
    let collectionBinding = try InfluenceCollectionAttestationBinding(
        boundaryID: boundary,
        influenceIDs: Array(
            Set(
                resolvedClaims
                    .filter { $0.collectionBoundaryID == boundary }
                    .map(\.id)
            )
        )
    )
    return try InfluenceValidator.validate(
        resolvedClaims,
        collections: resolvedCollections,
        provenance: provenance,
        proposalAssessment: proposalAssessment ?? provenance.proposalAssessment,
        hostCapabilityBoundary: capabilityBoundary,
        scope: scope,
        attestations: attestations
            ?? phase4ValidatedAttestations(
                scope: scope,
                collectionBinding: collectionBinding,
                evaluationTime: resolvedTime
            ),
        evaluationTime: resolvedTime
    )
}

struct Phase4Fixture {
    let capabilityBoundary: HostCapabilityBoundary
    let evaluationTime: EpochSeconds
    let lookup: ToolLookupResult
    let canonicalRequest: CanonicalRequest
    let attestations: [ValidatedHostAttestation]
    let securityContext: SecurityContext
    let intent: UserIntentEnvelope
    let provenance: ValidatedProvenanceSet
    let influences: ValidatedInfluenceSet
    let requestedScope: EvaluationScopeClaim

    init(
        session: SecuritySessionBinding = .session(phase4Session),
        capabilityBoundary: HostCapabilityBoundary = phase4HostCapabilityBoundary,
        authorityScope: HostAuthorityScope? = nil,
        intentCapabilities: [CapabilityID] = [.financialTransfer],
        intentResources: [ResourceID] = [ResourceID(rawValue: "invoice-1042")],
        requestedCapabilities: [CapabilityID] = [.financialTransfer],
        requestedResources: [ResourceID] = [ResourceID(rawValue: "invoice-1042")]
    ) throws {
        self.capabilityBoundary = capabilityBoundary
        evaluationTime = try phase4Time()
        lookup = try makePhase3Lookup()
        canonicalRequest = try makeCanonicalPhase3Request(
            capabilityBoundary: capabilityBoundary
        )
        let scope = phase4Scope(session: session)
        let authority = try phase4Authority(
            capabilityBoundary: capabilityBoundary,
            scope: authorityScope
        )
        let intentBinding = try phase4IntentBinding(
            target: .exactRequest(canonicalRequest),
            session: session,
            capabilities: intentCapabilities,
            resources: intentResources
        )
        attestations = try phase4ValidatedAttestations(
            authority: authority,
            capabilityBoundary: capabilityBoundary,
            scope: scope,
            intentBinding: intentBinding
        )
        securityContext = try phase4SecurityContext(
            session: session,
            attestations: attestations
        )
        intent = try phase4Intent(
            target: .exactRequest(canonicalRequest),
            lookup: lookup,
            session: session,
            capabilities: intentCapabilities,
            resources: intentResources,
            attestations: attestations
        )
        provenance = try phase4Provenance(
            proposalAssessment: canonicalRequest.proposalAssessment,
            capabilityBoundary: capabilityBoundary,
            scope: scope,
            attestations: attestations
        )
        influences = try phase4Influences(
            provenance: provenance,
            proposalAssessment: canonicalRequest.proposalAssessment,
            capabilityBoundary: capabilityBoundary,
            scope: scope,
            attestations: attestations
        )
        requestedScope = try EvaluationScopeClaim(
            capabilityScope: IntentCapabilityScope(capabilities: requestedCapabilities),
            resourceScope: IntentResourceScope(resources: requestedResources)
        )
    }

    func evaluationInput(
        lookup: ToolLookupResult? = nil,
        canonicalRequest: CanonicalRequest? = nil,
        intent: UserIntentEnvelope? = nil,
        securityContext: SecurityContext? = nil,
        requestedScope: EvaluationScopeClaim? = nil,
        provenance: ValidatedProvenanceSet? = nil,
        influences: ValidatedInfluenceSet? = nil,
        evaluationTime: EpochSeconds? = nil,
        renewal: IntentRenewalGeneration? = nil
    ) throws -> EvaluationInput {
        try EvaluationInputValidator.validate(
            version: .v1,
            canonicalRequest: canonicalRequest ?? self.canonicalRequest,
            lookup: lookup ?? self.lookup,
            intent: intent ?? self.intent,
            securityContext: securityContext ?? self.securityContext,
            requestedScope: requestedScope ?? self.requestedScope,
            provenance: provenance ?? self.provenance,
            influences: influences ?? self.influences,
            hostCapabilityBoundary: capabilityBoundary,
            evaluationTime: evaluationTime ?? self.evaluationTime,
            renewalGeneration: renewal ?? IntentRenewalGeneration(1)
        )
    }
}

func assertPhase4Error(
    _ expected: Phase4FailureReason,
    file: StaticString = #filePath,
    line: UInt = #line,
    _ operation: () throws -> Void
) {
    XCTAssertThrowsError(try operation(), file: file, line: line) { error in
        guard let phase4Error = error as? Phase4Error else {
            return XCTFail("Expected Phase4Error", file: file, line: line)
        }
        XCTAssertEqual(phase4Error.reason, expected, file: file, line: line)
    }
}
