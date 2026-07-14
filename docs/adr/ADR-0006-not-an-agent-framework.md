# ADR-0006: SecureToolKit Is Not an Agent Framework

- **Status:** Accepted for Phase 0
- **Date:** 2026-07-14

## Context

Agent frameworks commonly combine model invocation, planning, memory, tool routing, retries, and execution. Those responsibilities are useful but make it harder to isolate deterministic authorization and can accidentally treat model workflow state as authority.

## Decision

SecureToolKit will not provide model clients, prompts, planners, memory, agent loops, tool selection, retry orchestration, networking, or tool execution. It accepts proposals and explicit host security inputs, produces decisions/challenges/authorization/audit events, and stops before execution.

## Consequences

- SecureToolKit can integrate with many model and agent systems without trusting them.
- Host applications retain orchestration and execution responsibilities.
- Convenience APIs must not blur proposal, decision, authorization, and execution.
- Demo code will live outside the core and visibly preserve the boundary.

## Alternatives considered

- **Full agent framework:** rejected as outside the project goal and trusted-computing-base budget.
- **Optional executor plugin in core:** rejected because “optional” execution still weakens module and review boundaries.
- **Opinionated model provider integration:** rejected because provider transport is unrelated to authorization authority.

## Open questions

Phase 9 must decide how a reference host demonstrates integration without presenting demo execution or policy as production-ready.
