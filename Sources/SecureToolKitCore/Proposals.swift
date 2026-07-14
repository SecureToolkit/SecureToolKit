/// A conservative Phase 1 classification of source trust.
///
/// Only `unknown` and `untrusted` exist because Phase 1 has no attestation or
/// provenance-verification path. Callers cannot represent trusted provenance.
/// Phase 4 may add authenticated trust evidence without treating model claims as
/// authority.
public enum TrustClass: Sendable, Hashable {
    /// The source or verification state is missing or not understood.
    case unknown

    /// The source is explicitly treated as untrusted input.
    case untrusted
}

/// A descriptive source category for untrusted Phase 1 provenance.
///
/// The category is caller-supplied and never upgrades trust or grants authority.
/// Issuer and attestation semantics are deferred to Phase 4.
public enum ProvenanceSource: Sendable, Hashable {
    /// The source is not known or not represented by this API version.
    case unknown

    /// The value was supplied by a model.
    case model

    /// The value was supplied directly by a user-facing host path.
    case userInput

    /// The value came from retrieved content.
    case retrievedContent

    /// The value came from tool output and remains untrusted.
    case toolOutput
}

/// Untrusted origin information associated with proposal data.
///
/// Any caller may supply this descriptive Phase 1 record. It cannot express
/// trusted provenance, prove custody, authenticate an issuer, or grant authority.
/// Verification and trust upgrades are completed in Phase 4.
public struct Provenance: Sendable, Hashable {
    /// The descriptive source category.
    public let source: ProvenanceSource

    /// The conservative trust classification.
    public let trustClass: TrustClass

    /// Creates descriptive provenance that can only be unknown or untrusted.
    public init(source: ProvenanceSource, trustClass: TrustClass) {
        self.source = source
        self.trustClass = trustClass
    }
}

/// A record that untrusted content or a system may have shaped a proposal.
///
/// Any caller may construct this descriptive shell. It does not validate
/// influence completeness, raise trust, or grant authority. Binding and
/// completeness rules are completed in Phase 4.
public struct Influence: Sendable, Hashable {
    /// A caller-supplied resource reference, when one is available.
    public let resourceID: ResourceID?

    /// The conservative provenance of the influence.
    public let provenance: Provenance

    /// Creates an unvalidated influence record without inferring trust.
    public init(resourceID: ResourceID?, provenance: Provenance) {
        self.resourceID = resourceID
        self.provenance = provenance
    }
}

/// An untrusted proposal to use a named and versioned tool.
///
/// Proposal construction never validates arguments, authenticates a subject, or
/// grants authority. `Arguments` is a host-defined immutable value so Phase 1
/// does not select JSON, `Codable`, a schema language, or canonical bytes. Phase
/// 3 will define strict decoding and canonicalization.
public struct ToolProposal<Arguments: Sendable & Hashable>: Sendable, Hashable {
    /// The host-supplied proposal correlation identifier.
    public let id: ProposalID

    /// The untrusted claimed tool identifier.
    public let toolID: ToolID

    /// The untrusted claimed tool version.
    public let toolVersion: ToolVersion

    /// The host-defined, non-canonical, unvalidated arguments.
    public let arguments: Arguments

    /// Conservative provenance for the proposal.
    public let provenance: Provenance

    /// Known influences; Phase 1 does not claim this list is complete.
    public let influences: [Influence]

    /// Creates an unvalidated proposal value and grants no authority.
    public init(
        id: ProposalID,
        toolID: ToolID,
        toolVersion: ToolVersion,
        arguments: Arguments,
        provenance: Provenance,
        influences: [Influence]
    ) {
        self.id = id
        self.toolID = toolID
        self.toolVersion = toolVersion
        self.arguments = arguments
        self.provenance = provenance
        self.influences = influences
    }
}
