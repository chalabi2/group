// -*- mode: Bluespec; -*-
//
// types.qnt — core data types for the x/group module.
//
// Mirrors proto/cosmos/group/v1/types.proto and x/group/types.go.
module types {

  /// Addresses are modeled abstractly as strings (bech32 equivalent).
  type Addr = str

  /// Group identifiers (uint64 in Go; int here is unbounded).
  type GroupId = int

  /// Group policy identifiers (account addresses in Go, reused here).
  type PolicyAddr = Addr

  /// Proposal identifiers (uint64 in Go; int here is unbounded).
  type ProposalId = int

  /// Member weight. In Go this is math.Dec; we approximate with int.
  type Weight = int

  /// Member of a group.
  type Member = {
    address: Addr,
    weight:  Weight,
    /// metadata is modelled as absent/present via length (int) only.
    metadataLen: int,
  }

  /// Group: a set of members with a shared admin and total weight.
  type Group = {
    id:         GroupId,
    admin:      Addr,
    totalWeight: Weight,
    version:    int,
    /// Policies attached to this group.
    policies:   Set[PolicyAddr],
  }

  /// Decision-policy flavours implemented upstream.
  type DecisionKind =
    | Threshold
    | Percentage

  /// Decision policy. For Threshold the `amount` is absolute weight;
  /// for Percentage it's a permille (0..1000) to avoid floats.
  type DecisionPolicy = {
    kind:           DecisionKind,
    threshold:      Weight,    // only meaningful when kind = Threshold
    percentagePerMille: int,   // only meaningful when kind = Percentage
    windowSeconds:  int,       // voting window
    minExecutionSeconds: int,  // min execution period
  }

  /// Group policy (the account that can hold funds / execute msgs).
  type GroupPolicy = {
    address:  PolicyAddr,
    groupId:  GroupId,
    admin:    Addr,
    policy:   DecisionPolicy,
    version:  int,
  }

  /// Vote options. Identical to proto enum cosmos.group.v1.VoteOption.
  type VoteOption =
    | Unspecified
    | Yes
    | No
    | Abstain
    | NoWithVeto

  /// Ballot cast by a single member on a single proposal.
  type Vote = {
    voter:      Addr,
    option:     VoteOption,
    metadataLen: int,
  }

  /// Proposal lifecycle states.
  type ProposalStatus =
    | PSSubmitted
    | PSAccepted
    | PSRejected
    | PSAborted
    | PSWithdrawn

  /// Proposal execution result.
  type ExecutorResult =
    | ERNotRun
    | ERSuccess
    | ERFailure

  /// Proposal on a group policy.
  type Proposal = {
    id:            ProposalId,
    policyAddress: PolicyAddr,
    proposers:     Set[Addr],
    submittedAt:   int,         // block time (abstract clock ticks)
    groupVersion:  int,
    policyVersion: int,
    status:        ProposalStatus,
    executor:      ExecutorResult,
    // tally snapshot; accumulated as votes are cast (final_tally_result).
    yesWeight:     Weight,
    noWeight:      Weight,
    abstainWeight: Weight,
    vetoWeight:    Weight,
    // voting window close (submittedAt + windowSeconds).
    votingPeriodEnd: int,
  }
}
