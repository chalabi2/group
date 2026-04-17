// -*- mode: Bluespec; -*-
//
// group.qnt — top-level state machine.
//
// Wires `init` and `step` and re-exports the safety invariants for
// `quint verify`.
module group {
  import types.*
  import state.*
  import tally.*
  import messages.*
  import invariants.*

  //
  // Bounds on the abstract world. Kept tiny so model checking is
  // tractable; scenario tests can override.
  //
  pure val ADMIN_ADDRS = Set("admin1", "admin2")
  pure val MEMBER_ADDRS = Set("alice", "bob", "carol")
  pure val POLICY_ADDRS = Set("policy1", "policy2")
  pure val VOTE_OPTIONS: Set[VoteOption] = Set(Yes, No, Abstain, NoWithVeto)

  //
  // Initial state: empty world.
  //
  action init: bool = all {
    nowTime' = 0,
    nextGroupId' = 1,
    nextProposalId' = 1,
    groups' = Map(),
    members' = Map(),
    policies' = Map(),
    proposals' = Map(),
    votes' = Map(),
  }

  //
  // Non-deterministic step: pick any legal Msg* and fire it, or tick
  // the clock. This is the universal state relation used by
  // `quint verify --invariant`.
  //
  action step: bool = any {
    advanceClock(),

    // Create a group with an arbitrary admin + non-empty member set.
    nondet a = oneOf(ADMIN_ADDRS)
    nondet memberSet = oneOf(MEMBER_ADDRS.powerset().filter(s => s.size() > 0))
    val ms: Set[Member] = memberSet.map(addr => { address: addr, weight: 1, metadataLen: 0 })
    msgCreateGroup(a, ms),

    // Create a policy on an existing group.
    nondet a = oneOf(ADMIN_ADDRS)
    nondet gid = oneOf(groups.keys().union(Set(0)))  // 0 ensures the precond can fail
    nondet pa = oneOf(POLICY_ADDRS)
    val dp: DecisionPolicy = {
      kind: Threshold,
      threshold: 2,
      percentagePerMille: 500,
      windowSeconds: 3,
      minExecutionSeconds: 0,
    }
    msgCreateGroupPolicy(a, gid, pa, dp),

    // Submit a proposal on an existing policy.
    nondet pa = oneOf(policies.keys().union(Set("_none")))
    nondet proposer = oneOf(MEMBER_ADDRS)
    msgSubmitProposal(pa, Set(proposer)),

    // Vote on an open proposal.
    nondet pid = oneOf(proposals.keys().union(Set(0)))
    nondet voter = oneOf(MEMBER_ADDRS)
    nondet opt = oneOf(VOTE_OPTIONS)
    msgVote(pid, voter, opt),

    // Try to execute a proposal.
    nondet pid = oneOf(proposals.keys().union(Set(0)))
    msgExec(pid),

    // Withdraw a proposal.
    nondet pid = oneOf(proposals.keys().union(Set(0)))
    nondet addr = oneOf(MEMBER_ADDRS.union(ADMIN_ADDRS))
    msgWithdrawProposal(pid, addr),
  }

  //
  // Invariants packaged for `quint verify --invariant=safety`.
  //
  val safety: bool =
    tallyBoundedByGroupWeight
      and proposerIsMember
      and executionIsTerminal
      and deadProposalsDoNotExecute
      and policyHasGroup
}
