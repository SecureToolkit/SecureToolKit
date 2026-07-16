#!/usr/bin/env python3
"""Fail-closed structural checks for SecureToolKit's Phase 2 boundary."""

from pathlib import Path
import re
import sys


ROOT = Path(__file__).resolve().parents[1]
CORE = ROOT / "Sources" / "SecureToolKitCore"
MANIFEST = ROOT / "Package.swift"

PHASE2_VALUES = (
    "ToolRegistryFailureReason",
    "ToolRegistryField",
    "ToolRegistryError",
    "ToolRegistryLimits",
    "ToolRegistrySnapshotID",
    "ToolRegistrySnapshotVersion",
    "DocumentationReferenceID",
    "ToolLifecycleState",
    "ToolRiskClassification",
    "ToolSideEffectClassification",
    "ToolReversibilityClassification",
    "ToolSecurityMetadata",
    "ToolDisplayMetadata",
    "ToolDescriptiveMetadata",
    "ToolMetadata",
    "ToolDefinitionReference",
    "ToolLookupResult",
    "ToolRegistryDraft",
    "ToolRegistrySnapshot",
)


def fail(message: str) -> None:
    print(f"Phase 2 structural check failed: {message}", file=sys.stderr)
    raise SystemExit(1)


def strip_comments(source: str) -> str:
    source = re.sub(r"///.*", "", source)
    return re.sub(r"//(?!/).*", "", source)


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

    for type_name in PHASE2_VALUES:
        if re.search(
            rf"public\s+(?:struct|enum)\s+{type_name}\b[^{{]*\bSendable\b",
            combined,
        ) is None:
            fail(f"{type_name} is missing or not explicitly Sendable")

    forbidden = {
        "Foundation import": r"^\s*import\s+Foundation\b",
        "Apple-only import": (
            r"^\s*import\s+(?:LocalAuthentication|Security|AuthenticationServices|"
            r"CryptoKit|CloudKit|CoreData|Network)\b"
        ),
        "serialization conformance": r"\b(?:Codable|Encodable|Decodable)\b",
        "networking API": r"\b(?:URLSession|NWConnection|URLRequest|HTTPURLResponse)\b",
        "persistence API": r"\b(?:FileManager|UserDefaults|CoreData|SQLite|Keychain)\b",
        "ambient time or randomness": r"\b(?:Date|ContinuousClock|SuspendingClock|UUID)\s*\(",
        "ambient process state": r"\b(?:ProcessInfo|getenv|Locale\.current)\b",
        "tool execution API": r"\bfunc\s+(?:execute|invoke|runTool|callTool)\b",
        "stored executable function": r"\b(?:let|var)\s+\w+\s*:\s*[^\n=]*->",
        "escaping callback": r"@escaping",
        "global mutable state": r"^\s*(?:public\s+|internal\s+)?static\s+var\s+",
        "latest-version resolver": r"\b(?:latest|newest)Version\b",
    }
    for description, pattern in forbidden.items():
        if re.search(pattern, code, flags=re.MULTILINE | re.IGNORECASE):
            fail(f"core source contains prohibited {description}")

    definition_source = (CORE / "ToolDefinitions.swift").read_text(encoding="utf-8")
    definition_body = strip_comments(declaration_body(definition_source, "ToolDefinition"))
    definition_properties = set(
        re.findall(r"\bpublic\s+let\s+([A-Za-z][A-Za-z0-9_]*)\b", definition_body)
    )
    expected_definition_properties = {
        "id",
        "toolID",
        "version",
        "lifecycle",
        "schemaDefinition",
        "maximumCapabilities",
        "metadata",
    }
    if definition_properties != expected_definition_properties:
        fail("ToolDefinition stored-property boundary changed without structural review")
    if "public var schemaReference: SchemaReference" not in definition_body:
        fail("ToolDefinition must derive its schema reference from exact stored schema content")
    for token in (
        "URL",
        "endpoint",
        "callback",
        "executor",
        "command",
        "credential",
        "Authorization",
        "PolicyDecision",
    ):
        if re.search(rf"\b{re.escape(token)}\b", definition_body, flags=re.IGNORECASE):
            fail(f"ToolDefinition contains prohibited field or behavior {token!r}")

    error_source = (CORE / "ToolRegistryErrors.swift").read_text(encoding="utf-8")
    error_body = strip_comments(declaration_body(error_source, "ToolRegistryError"))
    error_properties = set(
        re.findall(r"\bpublic\s+let\s+([A-Za-z][A-Za-z0-9_]*)\b", error_body)
    )
    if error_properties != {"reason", "field", "limit"}:
        fail("ToolRegistryError may expose only reason, field, and limit")

    registry_source = (CORE / "ToolRegistry.swift").read_text(encoding="utf-8")
    for type_name in ("ToolLookupResult", "ToolRegistrySnapshot"):
        body = declaration_body(registry_source, type_name)
        if re.search(r"\bpublic\s+init\b", body):
            fail(f"{type_name} must not be publicly constructible")

    registry_code = strip_comments(registry_source)
    if "ToolProposal" in registry_code:
        fail("model proposal types must not access registry publication")
    if "func lookup(toolID: ToolID, version: ToolVersion)" not in registry_code:
        fail("registry must expose exact tool-and-version lookup")
    if "func publishInitial(" not in registry_code or "func publishSuccessor(" not in registry_code:
        fail("registry must expose explicit initial and successor publication")

    for path in source_files:
        lines = path.read_text(encoding="utf-8").splitlines()
        for index, line in enumerate(lines):
            if re.match(r"\s*public\s+", line):
                previous = lines[index - 1].lstrip() if index > 0 else ""
                if not previous.startswith("///"):
                    fail(f"undocumented public declaration at {path.name}:{index + 1}")


def main() -> None:
    check_manifest()
    check_sources()
    print("Phase 2 structural checks passed.")


if __name__ == "__main__":
    main()
