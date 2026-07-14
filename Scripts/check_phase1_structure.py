#!/usr/bin/env python3
"""Fail-closed structural checks for SecureToolKit's Phase 1 boundary."""

from pathlib import Path
import re
import sys


ROOT = Path(__file__).resolve().parents[1]
CORE = ROOT / "Sources" / "SecureToolKitCore"
MANIFEST = ROOT / "Package.swift"

IDENTIFIERS = (
    "ToolID",
    "ToolVersion",
    "ToolDefinitionID",
    "ProposalID",
    "IntentID",
    "PolicyID",
    "PolicyVersion",
    "DecisionID",
    "AuthorizationID",
    "ApprovalChallengeID",
    "AuditEventID",
    "IdempotencyKey",
    "SubjectID",
    "TenantID",
    "SessionID",
    "CapabilityID",
    "ResourceID",
)

PUBLIC_SHELLS = IDENTIFIERS + (
    "ToolDefinition",
    "ToolProposal",
    "UserIntentEnvelope",
    "SecurityContext",
    "Provenance",
    "Influence",
    "TrustClass",
    "Capability",
    "PolicyDecision",
    "Authorization",
    "ApprovalChallenge",
    "AuditEvent",
)

NON_PUBLICLY_CONSTRUCTIBLE = {
    "UserIntentEnvelope": CORE / "AuthenticatedContext.swift",
    "SecurityContext": CORE / "AuthenticatedContext.swift",
    "Authorization": CORE / "RestrictedArtifacts.swift",
    "ApprovalChallenge": CORE / "RestrictedArtifacts.swift",
    "AuditEvent": CORE / "RestrictedArtifacts.swift",
}


def fail(message: str) -> None:
    print(f"Phase 1 structural check failed: {message}", file=sys.stderr)
    raise SystemExit(1)


def declaration_body(source: str, type_name: str) -> str:
    match = re.search(rf"public\s+(?:struct|enum)\s+{type_name}\b", source)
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
    required = (
        'name: "SecureToolKitCore"',
        'name: "SecureToolKitTesting"',
        "dependencies: []",
        "swiftLanguageModes: [.v6]",
    )
    for token in required:
        if token not in manifest:
            fail(f"manifest is missing {token!r}")

    forbidden = (".executable(", ".executableTarget(", ".package(", ".plugin(", ".macro(")
    for token in forbidden:
        if token in manifest:
            fail(f"manifest contains prohibited declaration {token!r}")

    product_section = manifest.split("products:", 1)[1].split("dependencies:", 1)[0]
    if product_section.count(".library(") != 1:
        fail("manifest must expose exactly one library product")


def check_core_sources() -> None:
    source_files = sorted(CORE.glob("*.swift"))
    if not source_files:
        fail("SecureToolKitCore has no Swift sources")

    combined = "\n".join(path.read_text(encoding="utf-8") for path in source_files)

    if re.search(r"\btypealias\s+(" + "|".join(IDENTIFIERS) + r")\b", combined):
        fail("a security-relevant identifier is implemented as a typealias")

    for type_name in PUBLIC_SHELLS:
        declaration = re.search(
            rf"public\s+(?:struct|enum)\s+{type_name}\b[^{{]*\bSendable\b",
            combined,
        )
        if declaration is None:
            fail(f"{type_name} is missing or does not explicitly conform to Sendable")

    for identifier in IDENTIFIERS:
        matches = re.findall(rf"public\s+struct\s+{identifier}\b", combined)
        if len(matches) != 1:
            fail(f"{identifier} must be exactly one nominal public struct")

    code_only = re.sub(r"///.*", "", combined)
    code_only = re.sub(r"//(?!/).*", "", code_only)

    forbidden_patterns = {
        "executable closure": r"@escaping|\(\s*\)\s*(?:async\s*)?(?:throws\s*)?->",
        "execution API": r"\bfunc\s+(?:execute|invoke|runTool)\b",
        "networking": r"\b(?:URLSession|NWConnection|Network\.framework)\b",
        "persistence": r"\b(?:FileManager|UserDefaults|CoreData|SQLite|Keychain)\b",
        "Apple-only import": (
            r"^\s*import\s+(?:LocalAuthentication|Security|AuthenticationServices|"
            r"CryptoKit|CloudKit|CoreData|Network)\b"
        ),
        "serialization conformance": r"\b(?:Codable|Encodable|Decodable)\b",
    }
    for description, pattern in forbidden_patterns.items():
        if re.search(pattern, code_only, flags=re.MULTILINE):
            fail(f"core source contains prohibited {description}")

    trust_body = declaration_body(
        (CORE / "Proposals.swift").read_text(encoding="utf-8"), "TrustClass"
    )
    trust_cases = set(re.findall(r"^\s*case\s+([A-Za-z][A-Za-z0-9_]*)", trust_body, re.MULTILINE))
    if trust_cases != {"unknown", "untrusted"}:
        fail("TrustClass must contain exactly unknown and untrusted in Phase 1")

    for type_name, path in NON_PUBLICLY_CONSTRUCTIBLE.items():
        body = declaration_body(path.read_text(encoding="utf-8"), type_name)
        if re.search(r"\bpublic\s+init\b", body):
            fail(f"{type_name} must not expose a public initializer in Phase 1")

    policy_source = (CORE / "PolicyDecisions.swift").read_text(encoding="utf-8")
    code_only = re.sub(r"///.*", "", policy_source)
    if re.search(r"->\s*Authorization\b|\bAuthorization\s*\(", code_only):
        fail("PolicyDecision source creates or returns Authorization")

    for path in source_files:
        lines = path.read_text(encoding="utf-8").splitlines()
        for index, line in enumerate(lines):
            if re.match(r"\s*public\s+", line):
                previous = lines[index - 1].lstrip() if index > 0 else ""
                if not previous.startswith("///"):
                    fail(f"undocumented public declaration at {path.name}:{index + 1}")


def main() -> None:
    check_manifest()
    check_core_sources()
    print("Phase 1 structural checks passed.")


if __name__ == "__main__":
    main()
