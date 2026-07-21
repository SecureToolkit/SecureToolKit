# SecureToolKit Examples

> **Explanatory documentation only.** These examples are non-normative Host
> integration sketches. They are not production code, a Demo Application, or
> a substitute for the frozen protocol and accepted Phase 7 specifications.

SecureToolKit sits between untrusted tool proposals and Host-owned side
effects. The examples show how a Host can retain independent expectations,
call only public controlled transitions, validate deterministically, and keep
Consumption and Execution outside the library.

## Example overview

| Example | Focus |
|---|---|
| [Basic Authorization](BasicAuthorization/README.md) | Phase 6 issuance and pure Validation of an exact request |
| [Policy Evaluation](PolicyEvaluation/README.md) | Deterministic evaluation against a published policy snapshot |
| [Host Boundary](HostBoundary/README.md) | Genuine Host authority and boundary-identity continuity |
| [Human Confirmation](HumanConfirmation/README.md) | The complete Phase 7 evidence path from Policy through Validation |
| [Validation](Validation/README.md) | Independently retained expectations and non-consuming Validation |
| [Threat Model](ThreatModel/README.md) | Negative examples for mutation, replay, identity swap, boundary mismatch, and expiry |

Every guided example explains the problem and why its flow exists, then provides
architecture and sequence diagrams, small Swift fragments, the expected
lifecycle, threats prevented, common mistakes, and links back to the governing
documentation. The detailed Phase 4–6 walkthroughs provide the same orientation
around longer snippets.

## Learning order

1. Start with [Policy Evaluation](PolicyEvaluation/README.md) to see why a
   model proposal is input—not authority.
2. Read [Host Boundary](HostBoundary/README.md) to understand where authority
   originates and why descriptive equality is insufficient.
3. Follow [Basic Authorization](BasicAuthorization/README.md) for Phase 6
   issuance and Validation.
4. Continue to [Human Confirmation](HumanConfirmation/README.md) for the Phase
   7 evidence lifecycle.
5. Study [Validation](Validation/README.md) to retain expectations independently
   and preserve pure, repeatable Validation.
6. Finish with [Threat Model](ThreatModel/README.md) and exercise the negative
   paths before connecting any Host side effect.

The detailed historical walkthroughs remain available for
[Phase 4](PHASE_4.md), [Phase 5](PHASE_5.md), and [Phase 6](PHASE_6.md).

## Relationship to the protocol

The protocol documents are authoritative. These examples illustrate selected
valid call sequences but do not define fields, equality, precedence, versions,
limits, or failure semantics. If an example and an accepted or frozen protocol
document differ, the protocol document governs and the example is defective.

Start with the [Phase 1–6 protocol](../docs/SECURETOOLKIT_PROTOCOL.md), the
[Phase 7 architecture](../docs/PHASE_7_ARCHITECTURE.md), and the
[Phase 7 implementation contract](../docs/PHASE_7_IMPLEMENTATION_CONTRACT.md).

## Relationship to the implementation

Swift fragments use the public `SecureToolKitCore` API only. Names such as
`retainedEvaluationInput` represent Host-owned values prepared outside the
fragment; they do not imply hidden initializers or bypasses. Where construction
is controlled, examples use only the corresponding public transition.

The snippets deliberately omit adapters, persistence, networking, UI,
cryptography, trusted clocks, replay stores, audit stores, and executors. A Host
must supply those facilities where the protocol assigns them to the Host.

## Relationship to documentation

Use these guides as a navigation layer:

- [README](../README.md) explains the project and trust boundary.
- [Architecture](../ARCHITECTURE.md) defines component responsibilities.
- [Security model](../SECURITY_MODEL.md) and [threat model](../THREAT_MODEL.md)
  define the security posture.
- [Security invariants](../SECURITY_INVARIANTS.md) state the hard guarantees and
  Host obligations.
- [API design](../API_DESIGN.md) explains the public API philosophy.

## Host application boundary

In every example, the **Host means the application using SecureToolKit**. Names
such as `hostBoundary`, `retainedContext`, and `explicitValidationTime` stand for
values that application owns and supplies; they are not ambient library state.
See the README [responsibility matrix](../README.md#what-is-the-host).

No example treats a model response, Policy allow, confirmation, Authorization,
or successful Validation as permission to execute by itself. The Host must
still perform the required durable atomic single-use Consumption before its own
executor is invoked. SecureToolKit provides no executor and performs no
Execution.
