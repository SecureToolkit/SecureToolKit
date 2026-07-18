#!/usr/bin/env python3
"""Fail-closed structural checks for the Phase 6 authorization boundary."""

from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
CORE = ROOT / "Sources" / "SecureToolKitCore"
FILES = tuple(sorted(CORE.glob("Authorization*.swift")))


def fail(message: str) -> None:
    print(f"Phase 6 structural check failed: {message}", file=sys.stderr)
    raise SystemExit(1)


def strip_comments(source: str) -> str:
    source = re.sub(r"/\*.*?\*/", "", source, flags=re.DOTALL)
    source = re.sub(r"///.*", "", source)
    return re.sub(r"//(?!/).*", "", source)


def declaration_body(source: str, name: str) -> str:
    match = re.search(rf"public\s+(?:enum|struct)\s+{name}\b", source)
    if match is None:
        fail(f"missing public {name}")
    opening = source.find("{", match.end())
    depth = 0
    for index in range(opening, len(source)):
        depth += source[index] == "{"
        depth -= source[index] == "}"
        if depth == 0:
            return source[opening : index + 1]
    fail(f"unterminated {name}")
    return ""


def static_function_body(source: str, name: str) -> str:
    matches = tuple(
        re.finditer(rf"\b(?:private\s+)?static\s+func\s+{name}\b", source)
    )
    if len(matches) != 1:
        fail(f"expected exactly one static function {name}")
    opening = source.find("{", matches[0].end())
    if opening < 0:
        fail(f"missing body for static function {name}")
    depth = 0
    for index in range(opening, len(source)):
        depth += source[index] == "{"
        depth -= source[index] == "}"
        if depth == 0:
            return source[opening : index + 1]
    fail(f"unterminated static function {name}")
    return ""


def require_tokens(source: str, tokens: tuple[str, ...], description: str) -> None:
    for token in tokens:
        if token not in source:
            fail(f"{description} missing proof token: {token}")


def require_ordered_tokens(
    source: str,
    tokens: tuple[str, ...],
    description: str,
    *,
    exactly_once: bool = False,
) -> None:
    cursor = 0
    for token in tokens:
        if exactly_once and source.count(token) != 1:
            fail(f"{description} must contain exactly one ordered token: {token}")
        position = source.find(token, cursor)
        if position < 0:
            fail(f"{description} missing or reordered token: {token}")
        cursor = position + len(token)


def check_shared_authorization_checks(source: str) -> None:
    code = strip_comments(source)
    if re.search(
        r"^\s*(?:internal\s+)?enum\s+AuthorizationChecks\s*:\s*Sendable\s*\{",
        code,
        flags=re.MULTILINE,
    ) is None:
        fail("AuthorizationChecks must be one internal Sendable enum")
    if re.search(
        r"\b(?:public|package|open|fileprivate|private)\s+enum\s+AuthorizationChecks\b",
        code,
    ):
        fail("AuthorizationChecks must remain internal")
    if re.search(r"^\s*public\b", code, flags=re.MULTILINE):
        fail("AuthorizationChecks must expose no public declaration")

    top_level = re.findall(
        r"^(?:(?:public|internal|package|open|fileprivate|private)\s+)?"
        r"(?:enum|struct|class|actor|protocol|func|let|var|typealias)\s+(\w+)",
        code,
        flags=re.MULTILINE,
    )
    if top_level != ["AuthorizationChecks"]:
        fail("AuthorizationChecks.swift must contain only the internal helper enum")
    if re.search(
        r"^\s*(?:(?:public|internal|package|fileprivate|private)\s+)?"
        r"static\s+(?:let|var)\s+",
        code,
        flags=re.MULTILINE,
    ):
        fail("AuthorizationChecks must not contain stored static state")

    required_functions = {
        "validateIssuanceHostBoundary",
        "validateAllowedDecision",
        "validateDecisionEvaluationInput",
        "validatePolicyBinding",
        "validateRegistryBinding",
        "validateIdentityBinding",
        "validateGeneration",
        "effectiveScope",
        "authorizationLifetime",
        "validateObligations",
        "validateAuthorizationHostBoundary",
        "validateAuthorizationIdentity",
        "validateVersionAndGeneration",
        "validateBinding",
        "validateScope",
        "validateLifetime",
        "validateReplay",
        "validateMaximumEvaluationAge",
        "validateSnapshotCoherence",
    }
    actual_functions = set(
        re.findall(r"\b(?:private\s+)?static\s+func\s+(\w+)\b", code)
    )
    if actual_functions != required_functions:
        fail("AuthorizationChecks function inventory is incomplete or contains an alternative path")

    function_tokens = {
        "validateIssuanceHostBoundary": (
            "EvaluationInputValidator.isBound(",
            "policySnapshot.isBound(to: hostCapabilityBoundary)",
            ".hostAuthorityMismatch, field: .hostAuthority",
            ".hostAuthorityMismatch, field: .policy",
        ),
        "validateAllowedDecision": (
            "decision.outcome == .allow",
            "decision.outcome == .requireConfirmation",
            ".confirmationRequired",
            ".decisionNotAllowed",
        ),
        "validateDecisionEvaluationInput": (
            "decision.evaluationInput == evaluationInput",
            ".evaluationMismatch, field: .evaluationInput",
        ),
        "validatePolicyBinding": (
            "decision.binding.snapshot == snapshot",
            "decision.binding.snapshotID == snapshot.id",
            "decision.binding.snapshotVersion == snapshot.version",
            "snapshot.lookup(",
            "decision.binding.policyDefinition == exactPolicy",
            "PolicyEvaluator.evaluate(",
            "recomputed == decision",
            ".policyMismatch, field: .policy",
        ),
        "validateRegistryBinding": (
            "input.toolReference.snapshotID == snapshot.id",
            "input.toolReference.snapshotVersion == snapshot.version",
            "snapshot.lookup(reference: input.toolReference)",
            ".registryMismatch, field: .registry",
            ".toolMismatch, field: .tool",
        ),
        "validateIdentityBinding": (
            "input.intent.subjectID == input.securityContext.subjectID",
            "input.intent.tenantID == input.securityContext.tenantID",
            "input.intent.sessionBinding == input.securityContext.sessionBinding",
            "request.toolID == definition.toolID",
            "request.toolVersion == definition.version",
            "request.definitionID == definition.id",
            "request.toolReference.definition == definition",
            "request.schemaDefinition == definition.schemaDefinition",
            "request.schemaID == definition.schemaDefinition.id",
            "request.schemaVersion == definition.schemaDefinition.version",
            "request.boundResources == input.requestedScope.resourceScope.resources",
        ),
        "validateGeneration": (
            "generation.generation == input.renewalGeneration.generation",
            ".generationMismatch, field: .generation",
        ),
        "effectiveScope": (
            "definition.contains($0)",
            "hostCapabilities.contains($0)",
            "intendedCapabilities.contains($0)",
            "policyCapabilities.contains($0)",
            "capabilities == policyCapabilities",
            "hostResources.contains($0)",
            "intendedResources.contains($0)",
            "policyResources.contains($0)",
            "input.canonicalRequest.boundResources.contains($0)",
            "resources == policyResources",
            "return AuthorizationScope(",
        ),
        "authorizationLifetime": (
            "issuedAt >= input.evaluationTime",
            "request.expiresAt > issuedAt",
            "duration <= request.maximumLifetimeSeconds",
            "duration <= AuthorizationLimits.maximumLifetimeSeconds",
            "request.expiresAt <= input.intent.validity.expiresAt",
            "request.expiresAt <= input.securityContext.validity.expiresAt",
            "request.expiresAt <= $0.validity.expiresAt",
            "return AuthorizationLifetime(",
        ),
        "validateObligations": (
            "case .requireConfirmation:",
            "case .requireAuditEvent:",
            "case .maximumEvaluationAgeSeconds(let maximumAge):",
            "issuedAt >= input.evaluationTime",
            "issuedAt.value - input.evaluationTime.value <= maximumAge",
            "case .requireSingleUseAuthorization:",
            "case .requireCompleteInfluenceBoundary(let boundaryID):",
        ),
        "validateAuthorizationHostBoundary": (
            "EvaluationInputValidator.isBound(",
            "authorization.binding.policySnapshot.isBound(to: hostCapabilityBoundary)",
            ".hostAuthorityMismatch, field: .hostAuthority",
        ),
        "validateAuthorizationIdentity": (
            "authorization.id == context.authorizationID",
            ".authorizationIdentityMismatch",
            "field: .identifier",
        ),
        "validateVersionAndGeneration": (
            "authorization.version == .v1",
            "authorization.version == context.version",
            "authorization.generation == context.generation",
            "authorization.freshness.renewalGeneration.generation",
        ),
        "validateScope": (
            "let recomputed = try effectiveScope(",
            "authorization.scope.capabilities == recomputed.capabilities",
            "authorization.scope.capabilities == context.scope.capabilities",
            "authorization.scope.resources == recomputed.resources",
            "authorization.scope.resources == context.scope.resources",
        ),
        "validateMaximumEvaluationAge": (
            "case .maximumEvaluationAgeSeconds(let maximumAge)",
            "maximumAge > 0",
            "maximumAge <= PolicyLimits.maximumEvaluationAgeSeconds",
            "issuedAt >= evaluationTime",
            "issuedAt.value - evaluationTime.value <= maximumAge",
        ),
        "validateSnapshotCoherence": (
            "try validatePolicyBinding(",
            "reference.snapshotID == binding.registrySnapshot.id",
            "reference.snapshotVersion == binding.registrySnapshot.version",
            "binding.registrySnapshot.lookup(reference: reference)",
            "lookup.definition == binding.toolDefinition",
        ),
    }
    for name, tokens in function_tokens.items():
        require_tokens(static_function_body(code, name), tokens, name)

    ordered_shared_checks = {
        "validateIssuanceHostBoundary": (
            "EvaluationInputValidator.isBound(",
            ".hostAuthorityMismatch, field: .hostAuthority",
            "policySnapshot.isBound(to: hostCapabilityBoundary)",
            ".hostAuthorityMismatch, field: .policy",
        ),
        "validatePolicyBinding": (
            "decision.binding.snapshot == snapshot",
            "snapshot.lookup(",
            "decision.binding.policyDefinition == exactPolicy",
            "PolicyEvaluator.evaluate(",
            "recomputed == decision",
        ),
        "validateRegistryBinding": (
            "input.toolReference.snapshotID == snapshot.id",
            "snapshot.lookup(reference: input.toolReference)",
        ),
        "validateIdentityBinding": (
            "input.intent.subjectID == input.securityContext.subjectID",
            "input.intent.tenantID == input.securityContext.tenantID",
            "input.intent.sessionBinding == input.securityContext.sessionBinding",
            "request.toolID == definition.toolID",
            "request.boundResources == input.requestedScope.resourceScope.resources",
        ),
        "effectiveScope": (
            "let capabilities = requestedCapabilities.filter",
            "capabilities == policyCapabilities",
            "let resources = requestedResources.filter",
            "resources == policyResources",
            "return AuthorizationScope(",
        ),
        "authorizationLifetime": (
            "issuedAt >= input.evaluationTime",
            "request.expiresAt > issuedAt",
            "let duration = request.expiresAt.value - issuedAt.value",
            "duration <= request.maximumLifetimeSeconds",
            "request.expiresAt <= input.intent.validity.expiresAt",
            "return AuthorizationLifetime(",
        ),
        "validateAuthorizationHostBoundary": (
            "EvaluationInputValidator.isBound(",
            "authorization.binding.policySnapshot.isBound(to: hostCapabilityBoundary)",
            ".hostAuthorityMismatch, field: .hostAuthority",
        ),
        "validateVersionAndGeneration": (
            "authorization.version == .v1",
            ".unsupportedVersion, field: .version",
            "authorization.generation == context.generation",
            ".generationMismatch, field: .generation",
        ),
        "validateSnapshotCoherence": (
            "try validatePolicyBinding(",
            "reference.snapshotID == binding.registrySnapshot.id",
            "binding.registrySnapshot.lookup(reference: reference)",
            "lookup.definition == binding.toolDefinition",
        ),
    }
    for name, tokens in ordered_shared_checks.items():
        require_ordered_tokens(
            static_function_body(code, name),
            tokens,
            f"{name} fail-closed order",
        )

    require_ordered_tokens(
        static_function_body(code, "validateBinding"),
        (
            "binding.policyDecision == context.policyDecision",
            "binding.evaluationInput == context.evaluationInput",
            "binding.canonicalRequest == context.canonicalRequest",
            "binding.toolDefinition == context.toolDefinition",
            "binding.hostAuthority == binding.evaluationInput.hostAuthority",
            "binding.registrySnapshot == context.registrySnapshot",
            "binding.policySnapshot == context.policySnapshot",
            "try validateSnapshotCoherence(",
            "binding.subjectID == context.subjectID",
            "binding.tenantID == context.tenantID",
            "binding.sessionBinding == context.sessionBinding",
            "binding.delegationID == context.delegationID",
        ),
        "validation binding order",
    )
    require_ordered_tokens(
        static_function_body(code, "validateLifetime"),
        (
            "lifetime.issuedAt == context.lifetime.issuedAt",
            "authorization.freshness.evaluationTime == input.evaluationTime",
            "lifetime.issuedAt >= authorization.freshness.evaluationTime",
            "try validateMaximumEvaluationAge(authorization)",
            "lifetime.expiresAt > lifetime.issuedAt",
            "duration <= lifetime.maximumLifetimeSeconds",
            "evaluationTime >= lifetime.issuedAt",
            "evaluationTime < lifetime.expiresAt",
        ),
        "validation lifetime order",
    )
    require_ordered_tokens(
        static_function_body(code, "validateReplay"),
        (
            "replay.replayID == context.replayID",
            "replay.consumptionID == context.consumptionID",
            "replay.scope.authorizationID == authorization.id",
            "replay.consumptionContract == .atomicSingleUseRequired",
            "let expectedConsumptionBinding = AuthorizationConsumptionBinding(",
            "authorization.consumptionBinding == expectedConsumptionBinding",
        ),
        "validation replay and Consumption-field order",
    )


def check_sources() -> None:
    required = {
        "AuthorizationArtifacts.swift",
        "AuthorizationChecks.swift",
        "AuthorizationErrors.swift",
        "AuthorizationIdentifiers.swift",
        "AuthorizationModel.swift",
        "AuthorizationValidation.swift",
    }
    if {path.name for path in FILES} != required:
        fail("unexpected or missing Phase 6 source files")
    sources = {path.name: path.read_text(encoding="utf-8") for path in FILES}
    combined = "\n".join(sources[path.name] for path in FILES)
    code = strip_comments(combined)
    artifacts_source = sources["AuthorizationArtifacts.swift"]
    validation_source = sources["AuthorizationValidation.swift"]
    checks_source = sources["AuthorizationChecks.swift"]
    artifacts_code = strip_comments(artifacts_source)
    validation_code = strip_comments(validation_source)
    checks_code = strip_comments(checks_source)

    check_shared_authorization_checks(checks_source)

    expected_public_files = {
        "AuthorizationArtifacts.swift": {"Authorization", "AuthorizationIssuer"},
        "AuthorizationValidation.swift": {
            "AuthorizationValidationContext",
            "AuthorizationReference",
            "AuthorizationValidationResult",
            "AuthorizationValidator",
        },
    }
    for filename, expected in expected_public_files.items():
        actual = set(
            re.findall(
                r"^\s*public\s+(?:enum|struct)\s+(\w+)\b",
                sources[filename],
                flags=re.MULTILINE,
            )
        )
        if actual != expected:
            fail(f"{filename} public declaration inventory changed")
    if len(re.findall(r"^\s*public\s+", artifacts_source, re.MULTILINE)) != 12:
        fail("AuthorizationArtifacts.swift public declaration count changed")
    if len(re.findall(r"^\s*public\s+", validation_source, re.MULTILINE)) != 32:
        fail("AuthorizationValidation.swift public declaration count changed")

    values = (
        "AuthorizationID", "AuthorizationReplayID", "AuthorizationConsumptionID",
        "AuthorizationVersion", "AuthorizationGeneration", "AuthorizationFailureReason",
        "AuthorizationField", "AuthorizationError", "AuthorizationLimits",
        "AuthorizationScopeClaim", "AuthorizationScope", "AuthorizationLifetimeRequest",
        "AuthorizationLifetimeExpectation", "AuthorizationLifetime",
        "AuthorizationFreshness", "AuthorizationConsumptionContract",
        "AuthorizationReplayScope", "AuthorizationReplayBinding", "AuthorizationBinding",
        "AuthorizationConsumptionBinding",
        "Authorization", "AuthorizationIssuer", "AuthorizationValidationContext",
        "AuthorizationReference", "AuthorizationValidationResult", "AuthorizationValidator",
    )
    for name in values:
        if re.search(
            rf"public\s+(?:enum|struct)\s+{name}\b[^{{]*\bSendable\b", combined
        ) is None:
            fail(f"{name} is missing or not explicitly Sendable")

    for controlled in (
        "Authorization", "AuthorizationScope", "AuthorizationLifetime",
        "AuthorizationFreshness", "AuthorizationReplayScope",
        "AuthorizationReplayBinding", "AuthorizationBinding", "AuthorizationReference",
        "AuthorizationConsumptionBinding",
        "AuthorizationValidationResult",
    ):
        if re.search(r"\bpublic\s+init\b", declaration_body(combined, controlled)):
            fail(f"{controlled} must not expose a public initializer")

    authorization_body = declaration_body(combined, "Authorization")
    if re.search(r"\bpublic\s+var\b|\bvar\b", strip_comments(authorization_body)):
        fail("Authorization must be immutable")
    if len(re.findall(r"\bAuthorization\s*\(", code)) != 1:
        fail("Authorization construction must occur exactly once")
    issuer = declaration_body(artifacts_code, "AuthorizationIssuer")
    if "return Authorization(" not in issuer:
        fail("AuthorizationIssuer must be the sole construction path")

    issuer_delegation = (
        "AuthorizationChecks.validateIssuanceHostBoundary(",
        "AuthorizationChecks.validateAllowedDecision(",
        "AuthorizationChecks.validateDecisionEvaluationInput(",
        "AuthorizationChecks.validatePolicyBinding(",
        "AuthorizationChecks.validateRegistryBinding(",
        "AuthorizationChecks.validateIdentityBinding(",
        "AuthorizationChecks.validateGeneration(",
        "AuthorizationChecks.effectiveScope(",
        "AuthorizationChecks.authorizationLifetime(",
        "AuthorizationChecks.validateObligations(",
        "return Authorization(",
    )
    require_ordered_tokens(
        issuer,
        issuer_delegation,
        "issuer shared-check delegation",
        exactly_once=True,
    )

    forbidden = {
        "Foundation": r"^\s*import\s+Foundation\b",
        "serialization": r"\b(?:Codable|Encodable|Decodable|JSON\w*)\b",
        "type erasure": r"\b(?:Any|AnyHashable|NSObject)\b",
        "callback": r"@escaping|\b(?:let|var)\s+\w+\s*:\s*[^\n=]*->",
        "execution path": r"\b(?:func|var|let)\s+(?:execute|executor|invoke|runTool|callTool)\b",
        "networking": r"\b(?:URLSession|URLRequest|NWConnection|Network)\b",
        "persistence": r"\b(?:FileManager|UserDefaults|CoreData|SQLite|Redis|Keychain)\b",
        "hashing or cryptography": r"\b(?:Hasher|CryptoKit|CommonCrypto|SHA\w*|HMAC|digest|signature|privateKey)\b",
        "trust store": r"\bTrustStore\b",
        "ambient time": r"\b(?:Date|Clock\.now|ContinuousClock|SuspendingClock)\b",
        "randomness": r"\b(?:UUID|random|SystemRandomNumberGenerator)\b",
        "Phase 7 confirmation": r"\bApprovalChallenge\b",
        "Phase 7 artifact or transition": (
            r"\b(?:Phase7Versions|Phase7Identifiers|Phase7Errors|Phase7Limits|"
            r"ConfirmationRequirement|ProspectiveAuthorization|"
            r"ConfirmationPresentation|ConfirmationChallenge|ConfirmationEvidence|"
            r"ConfirmationArtifact|ConfirmationValidation|ConfirmedAuthorization|"
            r"ConfirmedAuthorizationConsumption|ConfirmedAuthorizationValidation|"
            r"deriveRequirement|constructChallenge|validateConfirmation)\b"
        ),
        "Consumption behavior": (
            r"\b(?:consume|consumed|consuming|ConsumptionStore|ReplayStore|"
            r"reserve|reservation|usedFlag)\b"
        ),
        "audit behavior": r"\b(?:AuditStore|recordAudit|writeAudit|emitAudit)\b",
        "global mutable state": r"^\s*(?:public\s+|internal\s+)?static\s+var\s+",
    }
    for description, pattern in forbidden.items():
        if re.search(pattern, code, flags=re.MULTILINE | re.IGNORECASE):
            fail(f"prohibited {description}")

    issue_signature = re.search(
        r"public static func issue\((.*?)\)\s*throws -> Authorization",
        issuer,
        flags=re.DOTALL,
    )
    if (
        issue_signature is None
        or issue_signature.group(1).count(
            "hostCapabilityBoundary: HostCapabilityBoundary"
        )
        != 1
    ):
        fail("issuer must require one explicit host capability boundary")
    validator = declaration_body(validation_code, "AuthorizationValidator")
    if "hostCapabilityBoundary: HostCapabilityBoundary" not in validator:
        fail("authorization validation must require an external host capability boundary")
    validator_delegation = (
        "AuthorizationChecks.validateAuthorizationHostBoundary(",
        "AuthorizationChecks.validateAuthorizationIdentity(",
        "AuthorizationChecks.validateVersionAndGeneration(",
        "AuthorizationChecks.validateBinding(",
        "AuthorizationChecks.validateScope(",
        "AuthorizationChecks.validateLifetime(",
        "AuthorizationChecks.validateReplay(",
        "return AuthorizationValidationResult(",
    )
    require_ordered_tokens(
        validator,
        validator_delegation,
        "validator shared-check delegation",
        exactly_once=True,
    )
    for bypass_token in (
        "PolicyEvaluator.evaluate(",
        "EvaluationInputValidator.isBound(",
        "expectedConsumptionBinding",
    ):
        if bypass_token in issuer or bypass_token in validator:
            fail(f"duplicated alternative security path outside AuthorizationChecks: {bypass_token}")
    if "public let hostAuthority: HostAuthority" not in combined:
        fail("authorization binding must retain exact host authority")
    if ".atomicSingleUseRequired" not in code:
        fail("single-use consumption contract is missing")
    if "evaluationTime: EpochSeconds" not in declaration_body(combined, "AuthorizationValidator"):
        fail("validation must receive explicit time")
    if code.count("PolicyEvaluator.evaluate(") != 1:
        fail("policy re-evaluation must have one authoritative shared implementation")
    if checks_code.count("try validatePolicyBinding(") != 1:
        fail("validator must reach the shared policy-binding check exactly once")
    context = declaration_body(combined, "AuthorizationValidationContext")
    if "public let authorizationID: AuthorizationID" not in context:
        fail("validation context must independently expect AuthorizationID")
    if "authorization.id == context.authorizationID" not in static_function_body(
        checks_code, "validateAuthorizationIdentity"
    ):
        fail("validator must compare the independent expected AuthorizationID")
    for token in (
        "public let consumptionBinding: AuthorizationConsumptionBinding",
        "authorization.consumptionBinding == expectedConsumptionBinding",
        "issuedAt: EpochSeconds",
        "case .maximumEvaluationAgeSeconds(let maximumAge)",
        "authorization.freshness.evaluationTime == input.evaluationTime",
        "lifetime.issuedAt >= authorization.freshness.evaluationTime",
        "issuedAt.value - evaluationTime.value <= maximumAge",
        "case evaluationTooOld",
    ):
        if token not in code:
            fail(f"missing RC0.2 Phase 6 binding {token!r}")


def check_tests_and_docs() -> None:
    test_count = sum(
        len(re.findall(r"^\s*func\s+test", path.read_text(encoding="utf-8"), re.MULTILINE))
        for path in (ROOT / "Tests").rglob("*.swift")
    )
    if test_count < 372:
        fail(f"RC0.1 baseline regressed below 372 XCTest methods: found {test_count}")
    issuance_tests = (ROOT / "Tests" / "SecureToolKitTesting" / "AuthorizationIssuanceTests.swift").read_text(encoding="utf-8")
    validation_tests = (ROOT / "Tests" / "SecureToolKitTesting" / "AuthorizationValidationTests.swift").read_text(encoding="utf-8")
    if "testIssuerRejectsDifferentHostCapabilityBoundary" not in issuance_tests:
        fail("missing issuer host capability substitution regression")
    if "testValidationRejectsDifferentHostCapabilityBoundary" not in validation_tests:
        fail("missing validator host capability substitution regression")
    rc02 = (ROOT / "Tests" / "SecureToolKitTesting" / "RC02SecurityRemediationTests.swift").read_text(encoding="utf-8")
    for test in (
        "testExpectedAuthorizationIDRejectsCrossAuthorizationSubstitution",
        "testDifferentAuthorizationsSharingCorrelationIDsRemainDistinct",
        "testMaximumEvaluationAgeExactBoundaryAndFailure",
        "testValidationRemainsRepeatableAndNonConsuming",
    ):
        if test not in rc02:
            fail(f"missing RC0.2 Phase 6 regression {test}")
    errata = (
        ROOT / "Tests" / "SecureToolKitTesting" / "AuthorizationLifetimeErrataTests.swift"
    ).read_text(encoding="utf-8")
    for test in (
        "testEqualIssueAndEvaluationTimeValidates",
        "testLaterIssueTimeWithinMaximumAgeValidatesIssuerArtifact",
        "testLaterIssueTimeAtMaximumAgeBoundaryValidates",
        "testLaterIssueTimeBeyondMaximumAgeRejectsIssuance",
        "testIssueTimeBeforeEvaluationTimeRejectsIssuance",
        "testIssuedAtArtifactSubstitutionRejectsExactValidation",
        "testEvaluationTimeSubstitutionRejectsExactValidation",
        "testFreshnessObligationRemovalOrMutationRejectsExactValidation",
        "testIssueBoundaryIsInclusiveAndExpiryBoundaryIsExclusive",
        "testLaterIssueTimeValidationIsDeterministicAndNonConsuming",
    ):
        if test not in errata:
            fail(f"missing RC0 frozen-contract errata regression {test}")
    ci = (ROOT / ".github" / "workflows" / "ci.yml").read_text(encoding="utf-8")
    for phase in range(1, 7):
        if f"python3 Scripts/check_phase{phase}_structure.py" not in ci:
            fail(f"CI does not execute Phase {phase} structural checker")
    required = (
        ROOT / "docs" / "PHASE_6_DECISIONS.md",
        ROOT / "Examples" / "PHASE_6.md",
        *(ROOT / "docs" / "adr" / name for name in (
            "ADR-0030-controlled-authorization-artifacts-and-issuance.md",
            "ADR-0031-exact-authorization-binding.md",
            "ADR-0032-intersection-only-authorization-scope.md",
            "ADR-0033-explicit-authorization-lifetime.md",
            "ADR-0034-replay-identity-validation-and-consumption-contract.md",
        )),
    )
    for path in required:
        if not path.is_file():
            fail(f"missing {path.relative_to(ROOT)}")
    for phase in range(1, 6):
        if not (ROOT / "Scripts" / f"check_phase{phase}_structure.py").is_file():
            fail(f"missing prior Phase {phase} checker")


def main() -> None:
    check_sources()
    check_tests_and_docs()
    print("Phase 6 structural checks passed.")


if __name__ == "__main__":
    main()
