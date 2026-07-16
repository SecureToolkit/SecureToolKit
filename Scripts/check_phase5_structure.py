#!/usr/bin/env python3
"""Fail-closed structural checks for the Phase 5 policy boundary."""

from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
CORE = ROOT / "Sources" / "SecureToolKitCore"
FILES = tuple(CORE.glob("Policy*.swift"))


def fail(message: str) -> None:
    print(f"Phase 5 structural check failed: {message}", file=sys.stderr)
    raise SystemExit(1)


def strip_comments(source: str) -> str:
    source = re.sub(r"/\*.*?\*/", "", source, flags=re.DOTALL)
    source = re.sub(r"///.*", "", source)
    return re.sub(r"//(?!/).*", "", source)


def declaration_body(source: str, name: str) -> str:
    match = re.search(rf"public\s+(?:indirect\s+)?(?:enum|struct)\s+{name}\b", source)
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


def check_package() -> None:
    manifest = (ROOT / "Package.swift").read_text(encoding="utf-8")
    if manifest.count(".library(") != 1 or ".executableTarget(" in manifest:
        fail("package must expose one library and no executable")
    if not re.search(r"dependencies\s*:\s*\[\s*\]", manifest):
        fail("package must remain dependency-free")


def check_sources() -> None:
    required_files = {
        "PolicyIdentifiers.swift", "PolicyErrors.swift", "PolicyModel.swift",
        "PolicySnapshot.swift", "PolicyEvaluation.swift", "PolicyDecisions.swift",
    }
    if required_files != {path.name for path in FILES}:
        fail("unexpected or missing Phase 5 source files")
    combined = "\n".join(path.read_text(encoding="utf-8") for path in FILES)
    code = strip_comments(combined)

    values = (
        "PolicyID", "PolicyVersion", "PolicySnapshotID", "PolicySnapshotVersion",
        "PolicyRuleID", "DecisionID", "PolicyPublicationFailure",
        "PolicyPublicationError", "PolicyEvaluationFailure", "PolicyEvaluationError",
        "PolicyLimits", "PolicyLifecycleState", "PolicyEffect", "PolicyObligation",
        "PolicyReasonCode", "PolicyScopeConstraint", "PolicyPredicate",
        "PolicyCondition", "PolicyRule", "PolicyDefinition", "PolicyDraft",
        "PolicySnapshot", "PolicyLookupFailure", "PolicyLookupError", "PolicyOutcome",
        "PolicyDecisionVersion", "PolicyDecisionBinding", "PolicyDecision",
        "PolicyEvaluator",
    )
    for name in values:
        if re.search(
            rf"public\s+(?:indirect\s+)?(?:enum|struct)\s+{name}\b[^{{]*\bSendable\b",
            combined,
        ) is None:
            fail(f"{name} is missing or not explicitly Sendable")

    for controlled in ("PolicySnapshot", "PolicyDecision"):
        if re.search(r"\bpublic\s+init\b", declaration_body(combined, controlled)):
            fail(f"{controlled} must not expose a public initializer")
    snapshot = declaration_body(combined, "PolicySnapshot")
    if "private let capabilityBoundary: HostCapabilityBoundary" not in snapshot:
        fail("PolicySnapshot must strongly retain the host capability boundary")
    if code.count("capabilityBoundary: HostCapabilityBoundary") < 4:
        fail("policy publication paths must require the host capability boundary")

    forbidden = {
        "Foundation": r"^\s*import\s+Foundation\b",
        "serialization": r"\b(?:Codable|Encodable|Decodable|JSON\w*)\b",
        "type erasure": r"\b(?:Any|AnyHashable|NSObject)\b",
        "closure or callback": r"@escaping|\b(?:let|var)\s+\w+\s*:\s*[^\n=]*->",
        "scripting or reflection": r"\b(?:eval|NSPredicate|NSSelector|Mirror|reflecting)\b",
        "regex policy": r"\bRegex\b",
        "clock or locale": r"\b(?:Date|Clock|TimeZone|Locale)\b",
        "randomness": r"\b(?:UUID|random|SystemRandomNumberGenerator)\b",
        "networking": r"\b(?:URLSession|URLRequest|NWConnection|Network)\b",
        "persistence": r"\b(?:FileManager|UserDefaults|CoreData|SQLite|Keychain)\b",
        "cryptographic hashing": r"\b(?:CryptoKit|CommonCrypto|SHA\w*|HMAC|digest|signature)\b",
        "authorization construction": r"\bAuthorization\s*\(",
        "confirmation construction": r"\bApprovalChallenge\s*\(",
        "execution": r"\bfunc\s+(?:execute|invoke|runTool|callTool)\b",
        "model classifier": r"\b(?:embedding|classifier|semanticSimilarity|LLM)\b",
        "global mutable state": r"^\s*(?:public\s+|internal\s+)?static\s+var\s+",
    }
    for description, pattern in forbidden.items():
        if re.search(pattern, code, flags=re.MULTILINE):
            fail(f"prohibited {description}")

    if "case all([PolicyCondition])" not in code or "case any([PolicyCondition])" not in code:
        fail("closed all/any condition model is missing")
    if re.search(r"\bcase\s+not\b", code):
        fail("Phase 5 must not introduce negation")
    for limit in (
        "maximumPoliciesPerSnapshot", "maximumRulesPerPolicy",
        "maximumConditionNodesPerRule", "maximumConditionDepth",
        "maximumChildrenPerCondition", "maximumObligationsPerRule",
        "maximumObligationsPerDecision", "maximumReasonsPerDecision",
        "maximumMatchedRules",
        "maximumResourcesPerConstraint", "maximumCapabilitiesPerConstraint",
        "maximumRulesPerSnapshot", "maximumConditionNodesPerSnapshot",
    ):
        if code.count(limit) < 2:
            fail(f"limit {limit} is not declared and enforced")

    evaluator = declaration_body(combined, "PolicyEvaluator")
    if "for rule in policy.rules" not in evaluator:
        fail("full-rule evaluation loop is missing")
    deny = evaluator.find("if denyMatched")
    confirmation = evaluator.find("if confirmationMatched")
    allow = evaluator.find("if allowMatched")
    if not (0 <= deny < confirmation < allow):
        fail("deny > confirmation > allow precedence is not visible")
    for token in (".policyMissing", ".noAllowRuleMatched", ".conditionIndeterminate"):
        if token not in evaluator:
            fail(f"fail-closed path {token} is missing")
    decision = declaration_body(combined, "PolicyDecision")
    for binding in ("binding", "evaluationInput", "outcome", "reasons", "matchedRuleIDs"):
        if re.search(rf"\bpublic\s+let\s+{binding}\b", decision) is None:
            fail(f"PolicyDecision is missing {binding}")
    if "filter(constraint.capabilities.contains)" not in evaluator \
            or "filter(constraint.resources.contains)" not in evaluator:
        fail("intersection-only capability/resource constraints are missing")
    for token in (
        "filter(input.hostAuthority.scope.capabilities.contains)",
        "filter(input.hostAuthority.scope.resources.contains)",
        "guard !values.isEmpty",
        ".emptyPredicateOperand",
    ):
        if token not in code:
            fail(f"missing RC0.1 fail-closed policy token {token!r}")
    for token in (
        "hostCapabilityBoundary: HostCapabilityBoundary",
        "hostAuthorityDomainMismatch",
        "snapshot.isBound(to: hostCapabilityBoundary)",
        "public let snapshot: PolicySnapshot",
        "public let policyDefinition: PolicyDefinition?",
        "case maximumEvaluationAgeSeconds(UInt64)",
    ):
        if token not in code:
            fail(f"missing RC0.2 policy binding {token!r}")


def check_tests_and_docs() -> None:
    test_count = sum(
        len(re.findall(r"^\s*func\s+test", path.read_text(encoding="utf-8"), re.MULTILINE))
        for path in (ROOT / "Tests").rglob("*.swift")
        if not path.name.startswith("Authorization") and path.name != "Phase6Fixtures.swift"
        and path.name != "RC02SecurityRemediationTests.swift"
    )
    if test_count != 265:
        fail(f"expected exact RC0.1 265 XCTest methods, found {test_count}")
    predicate_tests = (ROOT / "Tests" / "SecureToolKitTesting" / "PolicyPredicateTests.swift").read_text(encoding="utf-8")
    if "testEveryCollectionPredicateRejectsAnEmptyOperand" not in predicate_tests:
        fail("missing empty collection predicate regression test")
    rc02 = (ROOT / "Tests" / "SecureToolKitTesting" / "RC02SecurityRemediationTests.swift").read_text(encoding="utf-8")
    for test in (
        "testMixedBoundaryPolicyEvaluationRejectsBeforeRules",
        "testSameIDPolicyWithUnmatchedRuleRejectsIssuance",
        "testInvalidFreshnessObligationRejectsPublication",
        "testAggregatePolicyRuleLimitRejectsWithoutTruncation",
        "testAggregatePolicyConditionNodeLimitRejectsWithoutTruncation",
    ):
        if test not in rc02:
            fail(f"missing RC0.2 Phase 5 regression {test}")
    required = (
        ROOT / "docs" / "PHASE_5_DECISIONS.md",
        ROOT / "Examples" / "PHASE_5.md",
        *(ROOT / "docs" / "adr" / f"ADR-{number:04d}-{suffix}.md" for number, suffix in (
            (25, "policy-representation-and-bounded-condition-model"),
            (26, "policy-snapshots-and-publication"),
            (27, "decision-precedence-and-conflict-resolution"),
            (28, "capability-and-resource-constraint-evaluation"),
            (29, "policy-decision-binding-reasons-and-obligations"),
        )),
    )
    for path in required:
        if not path.is_file():
            fail(f"missing {path.relative_to(ROOT)}")
    for phase in range(1, 5):
        if not (ROOT / "Scripts" / f"check_phase{phase}_structure.py").is_file():
            fail(f"missing prior Phase {phase} checker")


def main() -> None:
    check_package()
    check_sources()
    check_tests_and_docs()
    print("Phase 5 structural checks passed.")


if __name__ == "__main__":
    main()
