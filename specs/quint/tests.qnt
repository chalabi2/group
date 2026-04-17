// -*- mode: Bluespec; -*-
//
// tests.qnt — deterministic scenario tests for the x/group model.
//
// Run with:   quint test specs/quint/tests.qnt
module tests {
  import types.*
  import state.*
  import tally.*
  import messages.*
  import invariants.*

  val alice = "alice"
  val bob = "bob"
  val carol = "carol"
  val admin = "admin"
  val policyA = "policyA"

  val thresholdPolicy: DecisionPolicy = {
    kind: Threshold,
    threshold: 2,
    percentagePerMille: 0,
    windowSeconds: 10,
    minExecutionSeconds: 0,
  }

  val threeMembers: Set[Member] = Set(
    { address: alice, weight: 1, metadataLen: 0 },
    { address: bob,   weight: 1, metadataLen: 0 },
    { address: carol, weight: 1, metadataLen: 0 },
  )

  action setupBasic(): bool = all {
    nowTime' = 0,
    nextGroupId' = 1,
    nextProposalId' = 1,
    groups' = Map(),
    members' = Map(),
    policies' = Map(),
    proposals' = Map(),
    votes' = Map(),
  }

  /// Lifecycle: create group → create policy → submit → 2 yes votes →
  /// exec passes with ERSuccess.
  run lifecycleHappyPath = {
    setupBasic().then(
      msgCreateGroup(admin, threeMembers)).then(
      msgCreateGroupPolicy(admin, 1, policyA, thresholdPolicy)).then(
      msgSubmitProposal(policyA, Set(alice))).then(
      msgVote(1, alice, Yes)).then(
      msgVote(1, bob, Yes)).then(
      msgExec(1)).then(
      assert(proposals.get(1).status == PSAccepted and
             proposals.get(1).executor == ERSuccess))
  }

  /// Rejection: 2 no votes out of 3 members; threshold 2 cannot be
  /// reached by the one remaining voter, so exec transitions to Rejected.
  run rejectionPath = {
    setupBasic().then(
      msgCreateGroup(admin, threeMembers)).then(
      msgCreateGroupPolicy(admin, 1, policyA, thresholdPolicy)).then(
      msgSubmitProposal(policyA, Set(alice))).then(
      msgVote(1, alice, No)).then(
      msgVote(1, bob, No)).then(
      msgExec(1)).then(
      assert(proposals.get(1).status == PSRejected))
  }

  /// Withdraw: submitter can withdraw while still submitted; afterwards
  /// the proposal never executes, even with yes votes already in.
  run withdrawPath = {
    setupBasic().then(
      msgCreateGroup(admin, threeMembers)).then(
      msgCreateGroupPolicy(admin, 1, policyA, thresholdPolicy)).then(
      msgSubmitProposal(policyA, Set(alice))).then(
      msgVote(1, alice, Yes)).then(
      msgWithdrawProposal(1, alice)).then(
      msgExec(1)).then(
      assert(proposals.get(1).status == PSWithdrawn and
             proposals.get(1).executor != ERSuccess))
  }

  /// Safety invariants hold after the happy path.
  run safetyHolds = {
    setupBasic().then(
      msgCreateGroup(admin, threeMembers)).then(
      msgCreateGroupPolicy(admin, 1, policyA, thresholdPolicy)).then(
      msgSubmitProposal(policyA, Set(alice))).then(
      msgVote(1, alice, Yes)).then(
      msgVote(1, bob, Yes)).then(
      msgExec(1)).then(
      assert(tallyBoundedByGroupWeight
        and proposerIsMember
        and executionIsTerminal
        and deadProposalsDoNotExecute
        and policyHasGroup))
  }
}
