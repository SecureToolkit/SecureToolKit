#!/usr/bin/env python3
"""Fail-closed structural checks for SecureToolKit's Phase 3 boundary."""

from pathlib import Path
import re
import sys


ROOT = Path(__file__).resolve().parents[1]
CORE = ROOT / "Sources" / "SecureToolKitCore"
MANIFEST = ROOT / "Package.swift"

PHASE3_VALUES = (
    "SchemaValidationFailureReason",
    "FieldPathComponent",
    "FieldPath",
    "SchemaValidationError",
    "SchemaLimits",
    "SchemaID",
    "SchemaVersion",
    "CanonicalizationVersion",
    "SchemaReference",
    "FieldName",
    "EnumCaseName",
    "FieldRequirement",
    "EnumSchema",
    "FieldKind",
    "FieldDefinition",
    "ObjectSchema",
    "SchemaDefinition",
    "StructuredField",
    "StructuredObject",
    "StructuredValue",
    "CanonicalRequest",
    "SchemaValidator",
)


def fail(message: str) -> None:
    print(f"Phase 3 structural check failed: {message}", file=sys.stderr)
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


def check_manifest() -> None:
    manifest = MANIFEST.read_text(encoding="utf-8")
    if "dependencies: []" not in manifest:
        fail("package dependencies must remain empty")
    if manifest.count(".library(") != 1:
        fail("manifest must expose exactly one library product")
    for token in (".executable(", ".executableTarget(", ".plugin(", ".macro(", ".package("):
        if token in manifest:
            fail(f"manifest contains prohibited declaration {token!r}")


def check_sources() -> None:
    source_files = sorted(CORE.glob("*.swift"))
    combined = "\n".join(path.read_text(encoding="utf-8") for path in source_files)
    code = strip_comments(combined)

    for type_name in PHASE3_VALUES:
        if re.search(
            rf"public\s+(?:(?:indirect\s+)?enum|struct)\s+{type_name}\b[^{{]*\bSendable\b",
            combined,
        ) is None:
            fail(f"{type_name} is missing or not explicitly Sendable")

    forbidden = {
        "Codable or synthesized serialization": r"\b(?:Codable|Encodable|Decodable)\b",
        "JSON API": r"\b(?:JSONDecoder|JSONEncoder|JSONSerialization|JSONValue)\b",
        "type-erased value": r"\b(?:AnyHashable|NSObject)\b|:\s*Any\b",
        "Foundation import": r"^\s*import\s+Foundation\b",
        "networking API": r"\b(?:URLSession|URLRequest|HTTPURLResponse|NWConnection|Network)\b",
        "persistence API": r"\b(?:FileManager|UserDefaults|CoreData|SQLite|Keychain)\b",
        "ambient state": r"\b(?:Locale|TimeZone|Date|UUID|ProcessInfo|getenv|random)\b",
        "parser API": r"\b(?:Parser|parse|decode|deserialize)\b",
        "hashing or cryptography": r"\b(?:CryptoKit|CommonCrypto|SHA\w*|HMAC|digest)\b",
        "tool execution API": r"\bfunc\s+(?:execute|invoke|runTool|callTool)\b",
        "stored executable function": r"\b(?:let|var)\s+\w+\s*:\s*[^\n=]*->",
        "escaping callback": r"@escaping",
        "global mutable state": r"^\s*(?:public\s+|internal\s+)?static\s+var\s+",
    }
    for description, pattern in forbidden.items():
        if re.search(pattern, code, flags=re.MULTILINE | re.IGNORECASE):
            fail(f"core source contains prohibited {description}")
    hasher_files = {
        path.name
        for path in source_files
        if "Hasher" in path.read_text(encoding="utf-8")
    }
    if hasher_files - {"HostAttestations.swift", "PolicySnapshot.swift", "ProposalAssessment.swift"}:
        fail("unexpected explicit Hashable implementation outside strong-boundary values")
    if any("ObjectIdentifier" in path.read_text(encoding="utf-8") for path in source_files):
        fail("controlled host-domain values must strongly retain reference identity")

    phase3_paths = [
        CORE / "SchemaErrors.swift",
        CORE / "SchemaModel.swift",
        CORE / "CanonicalRequest.swift",
    ]
    phase3_code = strip_comments("\n".join(path.read_text(encoding="utf-8") for path in phase3_paths))
    for token in (
        "Authorization",
        "ApprovalChallenge",
        "PolicyDecision",
        "SecurityContext",
        "UserIntentEnvelope",
        "AuditEvent",
        "URL",
        "credential",
        "endpoint",
        "executor",
    ):
        if re.search(rf"\b{re.escape(token)}\b", phase3_code, flags=re.IGNORECASE):
            fail(f"Phase 3 implementation contains later-phase concept {token!r}")

    proposal_source = (CORE / "Proposals.swift").read_text(encoding="utf-8")
    if "Dictionary" in strip_comments(proposal_source):
        fail("proposal input must not use Dictionary")

    model_source = (CORE / "SchemaModel.swift").read_text(encoding="utf-8")
    structured_object = declaration_body(model_source, "StructuredObject")
    if "[StructuredField]" not in structured_object:
        fail("StructuredObject must preserve field occurrences for duplicate detection")

    for type_name in ("FieldKind", "StructuredValue"):
        body = strip_comments(declaration_body(model_source, type_name))
        for token in (
            "Double",
            "Float",
            "Decimal",
            "Data",
            "Date",
            "UUID",
            "URL",
            "Regex",
            "Dictionary",
        ):
            if re.search(rf"\b{token}\b", body):
                fail(f"{type_name} contains unsupported Phase 3 type {token!r}")

    request_source = (CORE / "CanonicalRequest.swift").read_text(encoding="utf-8")
    request_body = declaration_body(request_source, "CanonicalRequest")
    if re.search(r"\bpublic\s+init\b", request_body):
        fail("CanonicalRequest must not be publicly constructible")
    if "private let representation: [UInt8]" not in request_body:
        fail("CanonicalRequest representation must remain opaque and immutable")
    if "public func canonicalBytes() -> [UInt8]" not in request_body:
        fail("CanonicalRequest must return an independent canonical byte copy")

    definition_source = (CORE / "ToolDefinitions.swift").read_text(encoding="utf-8")
    definition_body = strip_comments(declaration_body(definition_source, "ToolDefinition"))
    if "public let schemaDefinition: SchemaDefinition" not in definition_body:
        fail("ToolDefinition must bind complete exact schema content")
    for token in (
        "public let toolReference: ToolDefinitionReference",
        "public let schemaDefinition: SchemaDefinition",
        "public let boundResources: [ResourceID]",
        "case resourceID",
        "lookup.definition.schemaDefinition == schema",
    ):
        if token not in combined:
            fail(f"missing RC0.1 exact Phase 3 binding {token!r}")

    for path in source_files:
        lines = path.read_text(encoding="utf-8").splitlines()
        for index, line in enumerate(lines):
            if re.match(r"\s*public\s+", line):
                previous = lines[index - 1].lstrip() if index > 0 else ""
                if not previous.startswith("///"):
                    fail(f"undocumented public declaration at {path.name}:{index + 1}")


def check_tests_and_docs() -> None:
    test_count = 0
    phase4_test_files = {
        "HostAttestationTests.swift",
        "IntentSecurityContextTests.swift",
        "ProvenanceInfluenceTests.swift",
        "EvaluationInputTests.swift",
    }
    for path in (ROOT / "Tests").rglob("*.swift"):
        if (
            path.name in phase4_test_files
            or path.name.startswith("Policy")
            or path.name.startswith("Authorization")
            or path.name == "Phase5Fixtures.swift"
            or path.name == "Phase6Fixtures.swift"
            or path.name == "RC02SecurityRemediationTests.swift"
        ):
            continue
        test_count += len(re.findall(r"^\s*func\s+test", path.read_text(encoding="utf-8"), re.MULTILINE))
    if test_count != 90:
        fail(f"expected exact RC0.1 Phase 1-3 baseline of 90 XCTest methods, found {test_count}")
    canonical_tests = (ROOT / "Tests" / "SecureToolKitTesting" / "CanonicalRequestTests.swift").read_text(encoding="utf-8")
    for test in (
        "testSameSchemaIdentityAndVersionWithDifferentContentRejects",
        "testReviewedResourceKindDerivesExactResourcesAndDistinctBytes",
    ):
        if test not in canonical_tests:
            fail(f"missing RC0.1 regression test {test}")
    rc02 = (ROOT / "Tests" / "SecureToolKitTesting" / "RC02SecurityRemediationTests.swift").read_text(encoding="utf-8")
    for test in (
        "testCrossProposalAssessmentRejectsAtCanonicalization",
        "testCanonicalBytesDoNotImplyCompleteStructuralEquality",
    ):
        if test not in rc02:
            fail(f"missing RC0.2 Phase 3 regression {test}")
    request_source = (CORE / "CanonicalRequest.swift").read_text(encoding="utf-8")
    for token in (
        "public let proposalAssessment: ProposalAssessmentReference",
        "proposalAssessment.isBound(to: hostCapabilityBoundary)",
    ):
        if token not in request_source:
            fail(f"missing proposal-assessment continuity token {token!r}")

    required = (
        ROOT / "docs" / "PHASE_3_DECISIONS.md",
        ROOT / "docs" / "adr" / "ADR-0016-schema-model.md",
        ROOT / "docs" / "adr" / "ADR-0017-canonical-representation.md",
        ROOT / "docs" / "adr" / "ADR-0018-deterministic-field-ordering.md",
        ROOT / "docs" / "adr" / "ADR-0019-string-and-integer-policy.md",
    )
    for path in required:
        if not path.is_file():
            fail(f"missing required decision document {path.relative_to(ROOT)}")


def main() -> None:
    check_manifest()
    check_sources()
    check_tests_and_docs()
    print("Phase 3 structural checks passed.")


if __name__ == "__main__":
    main()
