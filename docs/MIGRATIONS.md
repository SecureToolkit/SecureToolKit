# Pre-1.0 Source Migrations

This is the current migration index. Apply migrations in order. The detailed
records remain separate so security-breaking changes retain reviewable history.

## RC0.1

Apply [RC0.1 Source Migration](RC0_1_MIGRATION.md) first. It introduces complete
schema/tool continuity, reviewed typed resource derivation, explicit host
authority ceilings, the retained host capability boundary, and nonempty
collection-valued policy operands.

## RC0.2

Then apply [RC0.2 Migration Guide](RC0_2_MIGRATION.md). It adds proposal
assessment continuity, role-specific authority composition, exact resource-free
semantics, independent policy-domain validation, explicit issuance freshness,
independent expected authorization identity, and complete future consumption
binding.

## Compatibility boundary

These are source migrations for a pre-1.0 in-memory API. There is no wire,
database, persistence, cryptographic-artifact, or executable migration. RC0.2
does not provide confirmation, audit persistence, trusted time, atomic
consumption, replay storage, revocation, or execution.

