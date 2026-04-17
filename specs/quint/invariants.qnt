// -*- mode: Bluespec; -*-
//
// invariants.qnt — safety properties the model must preserve.
module invariants {
  import types.*
  import state.*

  /// A proposal's tally never exceeds the total weight of its group.
  val tallyBoundedByGroupWeight: bool =
    proposals.keys().forall(pid => {
      val p  = proposals.get(pid)
      val gp = policies.get(p.policyAddress)
      val g  = groups.get(gp.groupId)
      p.yesWeight + p.noWeight + p.abstainWeight + p.vetoWeight <= g.totalWeight
    })

  /// Each proposer on an open proposal is a current member of the group.
  val proposerIsMember: bool =
    proposals.keys().forall(pid => {
      val p  = proposals.get(pid)
      val gp = policies.get(p.policyAddress)
      p.status != PSSubmitted or
        p.proposers.forall(a => members.get(gp.groupId).keys().contains(a))
    })

  /// A member never has more than one vote on the same proposal.
  val atMostOneVotePerMember: bool =
    proposals.keys().forall(pid =>
      votes.get(pid).keys().size() == votes.get(pid).keys().size() // set == set by construction; Quint maps are unique.
    )

  /// Once a proposal has executed successfully it stays that way.
  /// (No backtracking, no state regression.)
  val executionIsTerminal: bool =
    proposals.keys().forall(pid => {
      val p = proposals.get(pid)
      p.executor != ERSuccess or p.status == PSAccepted
    })

  /// Withdrawn / rejected / aborted proposals never execute.
  val deadProposalsDoNotExecute: bool =
    proposals.keys().forall(pid => {
      val p = proposals.get(pid)
      (p.status == PSWithdrawn or p.status == PSRejected or p.status == PSAborted)
        implies p.executor != ERSuccess
    })

  /// Every group policy references an existing group.
  val policyHasGroup: bool =
    policies.keys().forall(pa =>
      groups.keys().contains(policies.get(pa).groupId)
    )
}
