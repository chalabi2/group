// -*- mode: Bluespec; -*-
//
// state.qnt — state variables and pure helpers for the x/group model.
//
// Mirrors the keeper store layout in keeper/keeper.go, keys.go.
module state {
  import types.*

  //
  // Top-level state.
  //
  var nowTime:     int                       // block time (abstract tick).
  var nextGroupId: GroupId                   // seq for group ids.
  var nextProposalId: ProposalId             // seq for proposal ids.
  var groups:      GroupId -> Group          // table groups.
  var members:     GroupId -> Addr -> Member // group_member table.
  var policies:    PolicyAddr -> GroupPolicy // group_policy table.
  var proposals:   ProposalId -> Proposal    // proposal table.
  var votes:       ProposalId -> Addr -> Vote // vote table.

  //
  // Helpers — pure functions over the state.
  //

  /// All proposals on the given policy.
  pure def proposalsOn(ps: ProposalId -> Proposal, policy: PolicyAddr): Set[ProposalId] =
    keys(ps).filter(p => ps.get(p).policyAddress == policy)

  /// Is the proposal within its voting window?
  pure def withinWindow(p: Proposal, t: int): bool =
    t <= p.votingPeriodEnd

  /// Sum of current yes/no/abstain/veto weights.
  pure def tallyTotal(p: Proposal): Weight =
    p.yesWeight + p.noWeight + p.abstainWeight + p.vetoWeight

  /// Sum of every member weight in a group (trusted — equals totalWeight).
  pure def groupTotalWeight(g: Group): Weight = g.totalWeight

  /// Has the given proposer set any overlap with the group's members?
  pure def proposersAreMembers(
    ms: GroupId -> Addr -> Member,
    groupId: GroupId,
    proposers: Set[Addr]
  ): bool =
    proposers.forall(a => ms.get(groupId).keys().contains(a))

  /// Is the policy fresh enough to execute (policy.version matches proposal)?
  pure def policyFresh(p: Proposal, gp: GroupPolicy): bool =
    p.policyVersion == gp.version

  /// Is the group fresh enough to execute (group.version matches proposal)?
  pure def groupFresh(p: Proposal, g: Group): bool =
    p.groupVersion == g.version
}
