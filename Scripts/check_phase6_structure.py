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


def check_sources() -> None:
    required = {
        "AuthorizationArtifacts.swift",
        "AuthorizationErrors.swift",
        "AuthorizationIdentifiers.swift",
        "AuthorizationModel.swift",
        "AuthorizationValidation.swift",
    }
    if {path.name for path in FILES} != required:
        fail("unexpected or missing Phase 6 source files")
    combined = "\n".join(path.read_text(encoding="utf-8") for path in FILES)
    code = strip_comments(combined)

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
    issuer = declaration_body(combined, "AuthorizationIssuer")
    if "return Authorization(" not in issuer:
        fail("AuthorizationIssuer must be the sole construction path")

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
        "global mutable state": r"^\s*(?:public\s+|internal\s+)?static\s+var\s+",
    }
    for description, pattern in forbidden.items():
        if re.search(pattern, code, flags=re.MULTILINE | re.IGNORECASE):
            fail(f"prohibited {description}")

    for token in (
        "definition.contains($0)", "intendedCapabilities.contains($0)",
        "hostCapabilities.contains($0)", "policyCapabilities.contains($0)",
        "hostResources.contains($0)", "intendedResources.contains($0)",
        "policyResources.contains($0)",
    ):
        if token not in issuer:
            fail(f"intersection proof token missing: {token}")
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
    validator = declaration_body(combined, "AuthorizationValidator")
    if "hostCapabilityBoundary: HostCapabilityBoundary" not in validator:
        fail("authorization validation must require an external host capability boundary")
    if "public let hostAuthority: HostAuthority" not in combined:
        fail("authorization binding must retain exact host authority")
    if ".atomicSingleUseRequired" not in code:
        fail("single-use consumption contract is missing")
    if "evaluationTime: EpochSeconds" not in declaration_body(combined, "AuthorizationValidator"):
        fail("validation must receive explicit time")
    if code.count("PolicyEvaluator.evaluate(") < 2:
        fail("issuer and validator must reject same-ID policy snapshot substitution")
    context = declaration_body(combined, "AuthorizationValidationContext")
    if "public let authorizationID: AuthorizationID" not in context:
        fail("validation context must independently expect AuthorizationID")
    if "authorization.id == context.authorizationID" not in validator:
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
