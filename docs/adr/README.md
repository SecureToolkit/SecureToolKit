# Architecture Decision Record Index

ADRs are immutable decision history. They are not deleted when later work
changes part of a decision. “Amended” means the original decision remains active
except where the listed later ADR is more specific. “Superseded” means the
replaced decision must not be used for current implementation.

| ADRs | Topic | Current status |
|---|---|---|
| 0001–0006 | Repository goals, trust boundaries, authorization, policy, provenance, non-agent scope | Active |
| 0007–0011 | Swift/platform baseline, package boundary, serialization, CI, license | Active |
| 0012–0015 | Registry identity, snapshots, lifecycle, metadata/capabilities | Active |
| 0016–0019 | Schema, canonical representation, ordering, scalar policy | Active |
| 0020 | Authenticated intent | Active; amended by ADR-0036, ADR-0037, and ADR-0038 |
| 0021–0025 | Context, provenance, influence, evaluation input, policy model | Active |
| 0026 | Policy snapshots/publication | Active; amended by ADR-0036 and ADR-0040 |
| 0027–0028 | Evaluation precedence and scope constraints | Active |
| 0029 | Decision binding and obligations | Active; amended by ADR-0040 and ADR-0041 |
| 0030–0032 | Authorization construction, binding, and scope | Active; amended by ADR-0037 through ADR-0040 where applicable |
| 0033 | Original authorization lifetime | **Superseded by ADR-0041** for issuance-time and freshness semantics; expiry rules remain active only where ADR-0041 does not replace them |
| 0034 | Replay identity and consumption contract | Active; amended by ADR-0039 |
| 0035 | RC0.1 exact authority and continuity | Active historical foundation; amended by ADR-0036 and ADR-0040 |
| 0036–0041 | RC0.2 composition decisions | Active |

The authoritative current chain for authorization lifetime is ADR-0033 plus
ADR-0041, with ADR-0041 controlling every conflict: issuance receives an
explicit host-supplied time that may be later than evaluation time, and a
positive bounded maximum-evaluation-age obligation constrains that difference.

