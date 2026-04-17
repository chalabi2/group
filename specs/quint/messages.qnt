// -*- mode: Bluespec; -*-
//
// messages.qnt — state-transition actions, one per Msg* in proto/tx.proto.
//
// Each action mirrors the keeper method with the same name in
// keeper/msg_server.go. The model is deliberately lossy about the Go
// details (signer-checking, metadata validation, event emission) and
// keeps only the on-chain state changes observable across blocks.
module messages {
  import types.*
  import state.*
  import tally.*

  /// Tick the abstract clock forward by 1.
  action advanceClock(): bool = all {
    nowTime' = nowTime + 1,
    nextGroupId' = nextGroupId,
    nextProposalId' = nextProposalId,
    groups' = groups,
    members' = members,
    policies' = policies,
    proposals' = proposals,
    votes' = votes,
  }

  /// MsgCreateGroup: allocate next id, seed members, set admin.
  action msgCreateGroup(admin: Addr, ms: Set[Member]): bool = {
    val gid = nextGroupId
    val total = ms.fold(0, (acc, m) => acc + m.weight)
    val g: Group = {
      id: gid,
      admin: admin,
      totalWeight: total,
      version: 1,
      policies: Set(),
    }
    val memberMap = ms.fold(Map(), (acc: Addr -> Member, m: Member) => acc.put(m.address, m))
    all {
      ms.size() > 0,
      ms.forall(m => m.weight > 0),
      nowTime' = nowTime,
      nextGroupId' = nextGroupId + 1,
      nextProposalId' = nextProposalId,
      groups' = groups.put(gid, g),
      members' = members.put(gid, memberMap),
      policies' = policies,
      proposals' = proposals,
      votes' = votes,
    }
  }

  /// MsgCreateGroupPolicy: attach a decision policy under a fresh
  /// policy account. The policy address is supplied by the caller (in
  /// Go it's derived deterministically from the group id + seq).
  action msgCreateGroupPolicy(
    admin: Addr, gid: GroupId, pa: PolicyAddr, dp: DecisionPolicy
  ): bool = all {
    groups.keys().contains(gid),
    groups.get(gid).admin == admin,
    not(policies.keys().contains(pa)),
    val g = groups.get(gid)
    val gp: GroupPolicy = {
      address: pa,
      groupId: gid,
      admin: admin,
      policy: dp,
      version: 1,
    }
    all {
      nowTime' = nowTime,
      nextGroupId' = nextGroupId,
      nextProposalId' = nextProposalId,
      groups' = groups.put(gid, { ...g, policies: g.policies.union(Set(pa)) }),
      members' = members,
      policies' = policies.put(pa, gp),
      proposals' = proposals,
      votes' = votes,
    },
  }

  /// MsgSubmitProposal: create a proposal on a group policy.
  action msgSubmitProposal(
    pa: PolicyAddr, proposers: Set[Addr]
  ): bool = all {
    policies.keys().contains(pa),
    val gp = policies.get(pa)
    val g = groups.get(gp.groupId)
    all {
      proposersAreMembers(members, gp.groupId, proposers),
      val pid = nextProposalId
      val p: Proposal = {
        id: pid,
        policyAddress: pa,
        proposers: proposers,
        submittedAt: nowTime,
        groupVersion: g.version,
        policyVersion: gp.version,
        status: PSSubmitted,
        executor: ERNotRun,
        yesWeight: 0,
        noWeight: 0,
        abstainWeight: 0,
        vetoWeight: 0,
        votingPeriodEnd: nowTime + gp.policy.windowSeconds,
      }
      all {
        nowTime' = nowTime,
        nextGroupId' = nextGroupId,
        nextProposalId' = nextProposalId + 1,
        groups' = groups,
        members' = members,
        policies' = policies,
        proposals' = proposals.put(pid, p),
        votes' = votes.put(pid, Map()),
      },
    },
  }

  /// MsgVote: record a vote and update the running tally. In the Go
  /// implementation the final tally is recomputed on-the-fly; here we
  /// accumulate incrementally which is equivalent for valid traces.
  action msgVote(pid: ProposalId, voter: Addr, opt: VoteOption): bool = all {
    proposals.keys().contains(pid),
    val p = proposals.get(pid)
    all {
      p.status == PSSubmitted,
      withinWindow(p, nowTime),
      val gp = policies.get(p.policyAddress)
      members.get(gp.groupId).keys().contains(voter),
      not(votes.get(pid).keys().contains(voter)),
      val m = members.get(gp.groupId).get(voter)
      val v: Vote = { voter: voter, option: opt, metadataLen: 0 }
      val p1 = match opt {
        | Yes        => { ...p, yesWeight: p.yesWeight + m.weight }
        | No         => { ...p, noWeight: p.noWeight + m.weight }
        | Abstain    => { ...p, abstainWeight: p.abstainWeight + m.weight }
        | NoWithVeto => { ...p, vetoWeight: p.vetoWeight + m.weight }
        | Unspecified => p
      }
      all {
        nowTime' = nowTime,
        nextGroupId' = nextGroupId,
        nextProposalId' = nextProposalId,
        groups' = groups,
        members' = members,
        policies' = policies,
        proposals' = proposals.put(pid, p1),
        votes' = votes.put(pid, votes.get(pid).put(voter, v)),
      },
    },
  }

  /// MsgExec: attempt to execute. Settles the tally, sets status +
  /// executor. Identical state invariants to the Go path.
  action msgExec(pid: ProposalId): bool = all {
    proposals.keys().contains(pid),
    val p = proposals.get(pid)
    val gp = policies.get(p.policyAddress)
    val g = groups.get(gp.groupId)
    all {
      groupFresh(p, g),
      policyFresh(p, gp),
      val outcome = evalPolicy(p, g.totalWeight, gp.policy)
      val p1 = match outcome {
        | Pass    => { ...p, status: PSAccepted, executor: ERSuccess }
        | Fail    => { ...p, status: PSRejected }
        | Pending => p
      }
      all {
        nowTime' = nowTime,
        nextGroupId' = nextGroupId,
        nextProposalId' = nextProposalId,
        groups' = groups,
        members' = members,
        policies' = policies,
        proposals' = proposals.put(pid, p1),
        votes' = votes,
      },
    },
  }

  /// MsgWithdrawProposal: only the proposer (or the group policy admin)
  /// may withdraw, and only while still Submitted.
  action msgWithdrawProposal(pid: ProposalId, addr: Addr): bool = all {
    proposals.keys().contains(pid),
    val p = proposals.get(pid)
    all {
      p.status == PSSubmitted,
      p.proposers.contains(addr) or policies.get(p.policyAddress).admin == addr,
      nowTime' = nowTime,
      nextGroupId' = nextGroupId,
      nextProposalId' = nextProposalId,
      groups' = groups,
      members' = members,
      policies' = policies,
      proposals' = proposals.put(pid, { ...p, status: PSWithdrawn }),
      votes' = votes,
    },
  }
}
