# RC0.1 Source Migration

> Historical ordered migration step. New integrations should start with the
> [consolidated migration index](MIGRATIONS.md) and apply RC0.1 before RC0.2.

RC0.1 is a pre-1.0 security-breaking source migration. It changes no execution
behavior because SecureToolKit contains no executor.

1. Construct the complete `SchemaDefinition` before `ToolDefinition`, and pass it
   as `schemaDefinition:`. `schemaReference:` is no longer accepted.
2. Mark every argument that identifies an authority-relevant resource with the
   reviewed `FieldKind.resourceID` schema kind. It accepts the existing structured
   string value only after exact resource-identifier validation.
3. During authenticated application bootstrap, create one
   `HostCapabilityBoundary` and retain it outside untrusted plugin reach.
4. Construct `HostAuthorityScope` with exact capability and resource ceilings,
   include it in `HostAuthorityClaim`, and pass the retained boundary to
   `HostAuthorityValidator.validate`.
5. Pass the retained boundary to policy snapshot publication. Snapshots from a
   parallel boundary cannot be used for authorization issuance.
6. Pass that same retained boundary to `HostAttestationValidator.validate`,
   `AuthorizationIssuer.issue`, and
   `AuthorizationValidator.validate`. Never derive an expected boundary from an
   authorization artifact.
7. Remove empty collection operands from policy predicates. Publication now
   rejects them instead of allowing vacuous matches.

Hosts must revalidate policy and registry construction during migration. There
is no wire migration, database migration, persistence migration, or artifact
compatibility promise in RC0.1.
