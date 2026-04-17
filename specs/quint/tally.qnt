// -*- mode: Bluespec; -*-
//
// tally.qnt — decision-policy evaluation.
//
// Mirrors keeper/tally.go + types.go Allow() methods on each
// DecisionPolicy kind.
module tally {
  import types.*

  /// A tally outcome; corresponds to `DecisionPolicyResult` in Go.
  type Outcome =
    | Pass
    | Fail
    | Pending

  /// Evaluate a threshold-decision policy against a proposal.
  ///
  /// Semantics (verbatim from keeper/tally.go):
  ///   yes >= threshold                                 -> Pass
  ///   (no + abstain + veto) > (totalWeight - threshold) -> Fail (no way to reach threshold)
  ///   otherwise (window still open)                    -> Pending
  pure def thresholdOutcome(
    p: Proposal,
    totalWeight: Weight,
    threshold: Weight
  ): Outcome = {
    val undecided = totalWeight - (p.yesWeight + p.noWeight + p.abstainWeight + p.vetoWeight)
    val maxPossibleYes = p.yesWeight + undecided
    if (p.yesWeight >= threshold) Pass
    else if (maxPossibleYes < threshold) Fail
    else Pending
  }

  /// Evaluate a percentage-decision policy.
  ///
  /// Passes iff yes / totalWeight >= percentagePerMille / 1000 once the
  /// window closes; fails early if yes can no longer reach that fraction.
  pure def percentageOutcome(
    p: Proposal,
    totalWeight: Weight,
    percentagePerMille: int
  ): Outcome = {
    val undecided = totalWeight - (p.yesWeight + p.noWeight + p.abstainWeight + p.vetoWeight)
    val maxPossibleYes = p.yesWeight + undecided
    // Compare yes*1000 vs totalWeight*permille to avoid floats.
    if (p.yesWeight * 1000 >= totalWeight * percentagePerMille) Pass
    else if (maxPossibleYes * 1000 < totalWeight * percentagePerMille) Fail
    else Pending
  }

  /// Top-level dispatch.
  pure def evalPolicy(
    p: Proposal,
    totalWeight: Weight,
    dp: DecisionPolicy
  ): Outcome =
    match dp.kind {
      | Threshold  => thresholdOutcome(p, totalWeight, dp.threshold)
      | Percentage => percentageOutcome(p, totalWeight, dp.percentagePerMille)
    }

  /// Immediate pre-execution check corresponds to `PruneVotes=false`
  /// + `status == ACCEPTED`. This is the simplified model.
  pure def canExecute(p: Proposal): bool =
    p.status == PSAccepted and p.executor != ERSuccess
}
