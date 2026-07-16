#!/usr/bin/env python3
"""Fail-closed structural checks for SecureToolKit's Phase 4 boundary."""

from pathlib import Path
import re
import sys


ROOT = Path(__file__).resolve().parents[1]
CORE = ROOT / "Sources" / "SecureToolKitCore"

PHASE4_FILES = (
    CORE / "Phase4Errors.swift",
    CORE / "Phase4Identifiers.swift",
    CORE / "HostAttestations.swift",
    CORE / "HostCapabilityBoundary.swift",
    CORE / "AuthenticatedContext.swift",
    CORE / "Phase4Lineage.swift",
    CORE / "EvaluationInput.swift",
    CORE / "ProposalAssessment.swift",
)

PHASE4_VALUES = (
    "Phase4FailureReason",
    "Phase4Field",
    "Phase4Error",
    "Phase4Limits",
    "ContextID",
    "HostAuthorityID",
    "HostAttestationID",
    "ProvenanceID",
    "InfluenceID",
    "CollectionBoundaryID",
    "DelegationID",
    "EvidenceReferenceID",
    "EpochSeconds",
    "ValidityWindow",
    "SecuritySessionBinding",
    "IntentVersion",
    "SecurityContextVersion",
    "EvaluationInputVersion",
    "HostAttestationRole",
    "HostAuthorityClaim",
    "HostAuthority",
    "HostAttestationScope",
    "HostAttestationFact",
    "HostAttestationClaim",
    "ValidatedHostAttestation",
    "AuthenticationAssurance",
    "AuthenticationMethod",
    "SecurityContextClaim",
    "SecurityContextAttestationBinding",
    "SecurityContext",
    "IntentCapabilityScope",
    "IntentResourceScope",
    "IntentTarget",
    "IntentScope",
    "IntentRenewalGeneration",
    "UserIntentClaim",
    "UserIntentAttestationBinding",
    "UserIntentEnvelope",
    "ProvenanceSourceKind",
    "ProvenanceTransformation",
    "ProvenanceClaim",
    "ProvenanceAttestationBinding",
    "ProvenanceVerification",
    "ValidatedProvenanceTrust",
    "ProvenanceCoverage",
    "ValidatedProvenanceRecord",
    "ValidatedProvenanceSet",
    "InfluenceKind",
    "InfluenceClaim",
    "InfluenceCompletenessClaim",
    "InfluenceCollectionClaim",
    "InfluenceCollectionAttestationBinding",
    "ValidatedInfluenceCompleteness",
    "ValidatedInfluenceRecord",
    "ValidatedInfluenceCollection",
    "ValidatedInfluenceSet",
    "EvaluationScopeClaim",
    "EvaluationInput",
    "ProposalAssessmentID",
    "ProposalAssessmentClaim",
    "ProposalAssessmentReference",
)

CONTROLLED_VALUES = (
    "HostAuthority",
    "ValidatedHostAttestation",
    "SecurityContext",
    "UserIntentEnvelope",
    "ValidatedProvenanceRecord",
    "ValidatedProvenanceSet",
    "ValidatedInfluenceRecord",
    "ValidatedInfluenceCollection",
    "ValidatedInfluenceSet",
    "EvaluationInput",
)


def fail(message: str) -> None:
    print(f"Phase 4 structural check failed: {message}", file=sys.stderr)
    raise SystemExit(1)


def strip_comments(source: str) -> str:
    source = re.sub(r"/\*.*?\*/", "", source, flags=re.DOTALL)
    source = re.sub(r"///.*", "", source)
    return re.sub(r"//(?!/).*", "", source)


def declaration_body(source: str, type_name: str) -> str:
    match = re.search(rf"public\s+(?:(?:indirect\s+)?enum|struct)\s+{type_name}\b", source)
    if match is None:
        fail(f"missing public declaration for {type_name}")
    opening = source.find("{", match.end())
    if opening < 0:
        fail(f"cannot find declaration body for {type_name}")
    depth = 0
    for index in range(opening, len(source)):
        if source[index] == "{":
            depth += 1
        elif source[index] == "}":
            depth -= 1
            if depth == 0:
                return source[opening : index + 1]
    fail(f"unterminated declaration body for {type_name}")
    return ""


def check_sources() -> None:
    for path in PHASE4_FILES:
        if not path.is_file():
            fail(f"missing Phase 4 source {path.relative_to(ROOT)}")
    combined = "\n".join(path.read_text(encoding="utf-8") for path in PHASE4_FILES)
    code = strip_comments(combined)

    for type_name in PHASE4_VALUES:
        if re.search(
            rf"public\s+(?:(?:indirect\s+)?enum|struct)\s+{type_name}\b[^{{]*\bSendable\b",
            combined,
        ) is None:
            fail(f"{type_name} is missing or not explicitly Sendable")
    boundary_source = (CORE / "HostCapabilityBoundary.swift").read_text(encoding="utf-8")
    if re.search(r"public\s+final\s+class\s+HostCapabilityBoundary\b[^\{]*\bSendable\b", boundary_source) is None:
        fail("HostCapabilityBoundary must be an explicit Sendable final class")
    if "public struct HostAuthorityScope: Sendable, Hashable" not in boundary_source:
        fail("HostAuthorityScope is missing or not immutable")

    for type_name in CONTROLLED_VALUES:
        body = declaration_body(combined, type_name)
        if re.search(r"\bpublic\s+init\b", body):
            fail(f"controlled value {type_name} must not expose a public initializer")

    forbidden = {
        "Foundation import": r"^\s*import\s+Foundation\b",
        "Codable or serialization": r"\b(?:Codable|Encodable|Decodable)\b",
        "JSON API": r"\b(?:JSONDecoder|JSONEncoder|JSONSerialization|JSONValue)\b",
        "type-erased value": r"\b(?:Any|AnyHashable|NSObject)\b",
        "networking": r"\b(?:URLSession|URLRequest|HTTPURLResponse|NWConnection|Network)\b",
        "persistence": r"\b(?:FileManager|UserDefaults|CoreData|SQLite|Keychain)\b",
        "clock or ambient time": r"\b(?:Date|ContinuousClock|SuspendingClock|uptime|TimeZone|Locale)\b",
        "randomness": r"\b(?:UUID|random|SystemRandomNumberGenerator)\b",
        "cryptography or hashing": r"\b(?:CryptoKit|CommonCrypto|SHA\w*|HMAC|digest|signature)\b",
        "callback or executable closure": r"@escaping|\b(?:let|var)\s+\w+\s*:\s*[^\n=]*->",
        "execution method": r"\bfunc\s+(?:execute|invoke|runTool|callTool)\b",
        "global mutable state": r"^\s*(?:public\s+|internal\s+)?static\s+var\s+",
        "policy implementation": r"\b(?:PolicyEngine|PolicySnapshot|PolicyRule)\b",
        "policy outcome construction": r"\bPolicyDecision\s*\(",
        "authorization construction": r"\bAuthorization\s*\(",
    }
    for description, pattern in forbidden.items():
        if re.search(pattern, code, flags=re.MULTILINE | re.IGNORECASE):
            fail(f"Phase 4 source contains prohibited {description}")
    if "ObjectIdentifier" in combined:
        fail("Phase 4 must strongly retain host boundary objects")

    if re.search(
        r"\bpublic\s+let\s+(?:rawPrompt|rawDocument|rawContent|content|secret|token|privateKey)\b",
        code,
        flags=re.IGNORECASE,
    ):
        fail("Phase 4 public value stores prohibited raw content or secret material")

    if "case complete(attestationID: HostAttestationID)" not in code:
        fail("raw complete influence claims must require an attestation reference")
    exact_fact_bindings = (
        "fact: .securityContext(claim.attestationBinding)",
        "fact: .userIntent(claim.attestationBinding)",
        "fact: .provenance(claim.attestationBinding)",
        "fact: .influenceCollection(binding)",
    )
    for binding in exact_fact_bindings:
        if binding not in code:
            fail(f"missing exact structural host-attestation binding: {binding}")
    if "claim.transformations.contains(where: \\.preventsTrustUpgrade)" not in code:
        fail("provenance trust upgrades must reject unsupported transformations")

    evaluation_body = declaration_body(combined, "EvaluationInput")
    required_bindings = (
        "canonicalRequest",
        "toolReference",
        "hostAuthority",
        "intent",
        "securityContext",
        "requestedScope",
        "provenance",
        "influences",
        "attestations",
        "evaluationTime",
        "renewalGeneration",
    )
    for binding in required_bindings:
        if re.search(rf"\bpublic\s+let\s+{binding}\b", evaluation_body) is None:
            fail(f"EvaluationInput is missing exact binding {binding}")
    for token in (
        "capabilityBoundary: HostCapabilityBoundary",
        "public let scope: HostAuthorityScope",
        "public let hostAuthority: HostAuthority",
        "attestations.allSatisfy({",
        "requested.resourceScope.resources == canonicalRequest.boundResources",
        "hostAuthority.scope.capabilities.contains",
        "hostAuthority.scope.resources.contains",
        "request.toolReference == lookup.reference",
    ):
        if token not in combined:
            fail(f"missing RC0.1 host/exact binding {token!r}")
    attestation_validator = declaration_body(combined, "HostAttestationValidator")
    if attestation_validator.count("capabilityBoundary: HostCapabilityBoundary") < 3:
        fail("all host attestation validation paths must require the capability boundary")
    for token in (
        "private let capabilityBoundary: HostCapabilityBoundary",
        "self.capabilityBoundary === capabilityBoundary",
        "public let proposalAssessment: ProposalAssessmentReference",
        "provenance.proposalAssessment == canonicalRequest.proposalAssessment",
        "influences.proposalAssessment == canonicalRequest.proposalAssessment",
        "case duplicateRoleAuthority",
        "case authorityScopeMismatch",
    ):
        if token not in combined:
            fail(f"missing RC0.2 Phase 4 binding {token!r}")

    limit_tokens = (
        "maximumIntentCapabilities",
        "maximumIntentResources",
        "maximumProvenanceRecords",
        "maximumProvenanceTransformations",
        "maximumInfluenceRecords",
        "maximumInfluenceEdges",
        "maximumAttestations",
        "maximumCollectionBoundaries",
    )
    for token in limit_tokens:
        if code.count(token) < 2:
            fail(f"Phase 4 collection bound {token} is not declared and enforced")

    for path in sorted(CORE.glob("*.swift")):
        lines = path.read_text(encoding="utf-8").splitlines()
        for index, line in enumerate(lines):
            if re.match(r"\s*public\s+", line):
                previous = lines[index - 1].lstrip() if index > 0 else ""
                if not previous.startswith("///"):
                    fail(f"undocumented public declaration at {path.name}:{index + 1}")


def check_tests_and_docs() -> None:
    test_count = 0
    for path in (ROOT / "Tests").rglob("*.swift"):
        if (
            path.name.startswith("Policy")
            or path.name.startswith("Authorization")
            or path.name in {"Phase5Fixtures.swift", "Phase6Fixtures.swift"}
            or path.name == "RC02SecurityRemediationTests.swift"
        ):
            continue
        test_count += len(
            re.findall(r"^\s*func\s+test", path.read_text(encoding="utf-8"), re.MULTILINE)
        )
    if test_count != 178:
        fail(f"expected exact RC0.1 pre-Phase-5 baseline of 178 XCTest methods, found {test_count}")
    evaluation_tests = (ROOT / "Tests" / "SecureToolKitTesting" / "EvaluationInputTests.swift").read_text(encoding="utf-8")
    for test in (
        "testHostAuthorityCapabilityCeilingRejectsRequestedBroadening",
        "testHostAuthorityResourceCeilingRejectsRequestedBroadening",
        "testRequestedResourceMustEqualArgumentDerivedResources",
        "testSameClaimsFromDifferentHostCapabilityBoundaryReject",
        "testSameIdentityToolDefinitionMetadataSubstitutionRejects",
    ):
        if test not in evaluation_tests:
            fail(f"missing RC0.1 regression test {test}")
    host_tests = (ROOT / "Tests" / "SecureToolKitTesting" / "HostAttestationTests.swift").read_text(encoding="utf-8")
    if "testHostAuthorityScopeBoundariesAreExactAndDeterministic" not in host_tests:
        fail("missing host authority scope boundary regression")
    rc02 = (ROOT / "Tests" / "SecureToolKitTesting" / "RC02SecurityRemediationTests.swift").read_text(encoding="utf-8")
    for test in (
        "testResourceFreeRequestCompletesAuthorizationProtocol",
        "testEmptyResourceScopeIsNotWildcard",
        "testChangedAssessmentContentRejectsAtEvaluationHandoff",
        "testSeparateAuthenticationAndIntentAuthoritiesCompose",
        "testCollectorCannotManufactureAuthenticationEvidence",
        "testRoleAuthorityFromAnotherBoundaryRejects",
        "testBoundaryIsStronglyRetainedAndReplacementRejects",
    ):
        if test not in rc02:
            fail(f"missing RC0.2 Phase 4 regression {test}")

    required = (
        ROOT / "docs" / "PHASE_4_DECISIONS.md",
        ROOT / "docs" / "adr" / "ADR-0020-authenticated-intent-model.md",
        ROOT / "docs" / "adr" / "ADR-0021-security-context-and-host-attestations.md",
        ROOT / "docs" / "adr" / "ADR-0022-provenance-and-trust-upgrades.md",
        ROOT / "docs" / "adr" / "ADR-0023-influence-and-completeness.md",
        ROOT / "docs" / "adr" / "ADR-0024-evaluation-input-and-freshness.md",
    )
    for path in required:
        if not path.is_file():
            fail(f"missing required Phase 4 decision document {path.relative_to(ROOT)}")


def main() -> None:
    check_sources()
    check_tests_and_docs()
    print("Phase 4 structural checks passed.")


if __name__ == "__main__":
    main()
