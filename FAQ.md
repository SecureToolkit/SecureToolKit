# Frequently Asked Questions

## What is SecureToolKit?

SecureToolKit is a Swift 6 library that evaluates deterministic security rules
between an untrusted model-generated tool proposal and a Host-owned tool.

## Is it an agent framework?

No. It does not plan tasks, call models, select prompts, run tools, or manage an
agent loop.

## Does an LLM ever authorize an action?

No. Model output is always untrusted. Authority must originate from
authenticated Host context and pass exact deterministic checks.

## How is this different from ordinary authorization?

Traditional authorization commonly starts with an authenticated principal and
a known operation. LLM applications must first establish what tool and
arguments were actually proposed, how untrusted content influenced them, and
whether they match reviewed schemas, intent, policy, and Host authority.
SecureToolKit makes those bindings explicit before Authorization can exist.

## Does SecureToolKit execute tools?

No. Execution is permanently outside the library. The Host validates evidence,
atomically consumes the relevant identity, and invokes its own executor.

## Does successful validation consume an Authorization?

No. Validation is pure, repeatable, and non-consuming. Atomic single use is a
mandatory Host contract and is not implemented as storage in this package.

## Does Phase 7 provide a confirmation dialog or biometric authentication?

No. Phase 7 defines deterministic confirmation evidence and bindings. UI,
localization, biometrics, authentication mechanisms, and platform adapters are
Host responsibilities.

## Is confirmation the same as authentication?

No. Authentication evidence cannot substitute for Confirmation Authority or an
explicit affirmative response bound to the exact challenge.

## Is SecureToolKit production-ready?

No production-readiness approval is claimed. A production Host still needs
trusted time, cryptographic authenticity where required, durable replay and
atomic Consumption controls, revocation, audit persistence, executor binding,
operations, and deployment controls.

## What platforms are supported?

The package declares macOS 13, iOS 16, tvOS 16, watchOS 9, and visionOS 1 and
uses Swift 6 language mode. Linux is supported through Swift Package Manager.
Only platforms with current release evidence should be described as validated.

## Does the package have dependencies?

No. The Swift package currently has no third-party package dependencies.

## Where should I start?

Read the [README](README.md), [security model](SECURITY_MODEL.md),
[architecture](ARCHITECTURE.md), and [documentation index](docs/README.md).
Integration examples are under [Examples](Examples/README.md).

## How do I report a security issue?

Follow [SECURITY.md](SECURITY.md). Never post exploit details, secrets,
customer data, or raw prompts in a public issue.
