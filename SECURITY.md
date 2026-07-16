# Security Policy

## Supported security baseline

The maintained baseline is the Phase 1–6 RC0 final source state described in
[docs/README.md](docs/README.md). It is a pre-1.0 structural authorization
library, not a complete production authorization system. No released version is
currently claimed production-ready.

## Reporting a vulnerability

Do not include secrets, credentials, raw prompts, customer data, or exploit data
from systems you do not own in an issue. A private security-reporting channel has
not yet been published. Until maintainers configure one, do not open a public
issue containing exploit details; contact the repository owner through a private
channel already established with you.

The missing published private reporting route is a release-governance gap and
must be resolved before a public production release. This document does not
promise response times or create an unavailable contact mechanism.

## Scope boundaries

Reports about authorization substitution, scope broadening, nondeterminism,
fail-open behavior, privacy leakage, or a path from decision to execution are in
scope. SecureToolKit contains no executor, confirmation UI, persistent replay
store, trusted clock, cryptography, networking, or audit sink.

