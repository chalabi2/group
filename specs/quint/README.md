# `x/group` Quint formal specification

A machine-checkable model of the on-chain semantics of the `x/group`
module. The model is written in [Quint](https://quint-lang.org/), the
modern surface syntax for TLA+.

## Why this exists

`x/group` is the backbone of DAOs and permissioned governance on many
Cosmos chains; the decision-policy tally logic in
[`keeper/tally.go`](../../keeper/tally.go) is subtle enough that manual
review is unsatisfying. A Quint model lets us pin down the intended
semantics in a form that can be mechanically checked and evolved as the
module grows.

## Files

| File              | Mirrors (Go)                           | Purpose |
| ----------------- | -------------------------------------- | ------- |
| `types.qnt`       | `types.go`, `proto/cosmos/group/v1/types.proto` | Core data shapes (Member, Policy, Proposal, Vote, …). |
| `state.qnt`       | `keeper/keeper.go`, `keys.go`          | State variables + pure helpers over them. |
| `tally.qnt`       | `keeper/tally.go`                      | Decision-policy evaluation: `Pass / Fail / Pending`. |
| `messages.qnt`    | `keeper/msg_server.go`                 | One action per `Msg*`. |
| `invariants.qnt`  | module spec, `keeper/invariants.go`    | Safety invariants. |
| `group.qnt`       | `module/module.go`                     | `init` + non-deterministic `step` for model checking. |
| `tests.qnt`       | integration tests                      | Deterministic scenario tests (`quint test`). |

The model is intentionally lossy about surface-level Go details —
signer validation, metadata length checks, event emission — and keeps
only the state that is observable across blocks.

## Running

Install Quint once:

```bash
npm install -g @informalsystems/quint
```

Then:

```bash
# From the repo root
make quint-typecheck     # quint typecheck specs/quint/group.qnt
make quint-test          # quint test     specs/quint/tests.qnt
make quint-verify        # both of the above
```

Invariant-based model checking (random simulator):

```bash
quint run specs/quint/group.qnt \
  --invariant=safety \
  --max-samples=10000 \
  --max-steps=30
```

## Invariants checked

- `tallyBoundedByGroupWeight` — cumulative yes+no+abstain+veto never
  exceeds the group's total weight.
- `proposerIsMember` — every proposer on an open proposal is a current
  group member.
- `executionIsTerminal` — a proposal that has executed successfully is
  `Accepted`.
- `deadProposalsDoNotExecute` — `Withdrawn / Rejected / Aborted`
  proposals never reach `ERSuccess`.
- `policyHasGroup` — every registered group policy points at an
  existing group.

## Scope

The current model covers the _on-chain_ state machine: create/update
groups, create policies, submit / vote / exec / withdraw proposals. It
does **not** model:

- The `x/group` ABCI `EndBlocker` pruning of expired proposals (planned).
- Consensus-version migration (`migrations/v2/`) — handled by upstream
  tests.
- Arbitrary executed messages — we track `ExecutorResult` but not the
  downstream state of the messages the proposal dispatched.

Future work: an `EndBlocker` action that expires proposals and a
liveness property stating "every proposal eventually leaves the
`Submitted` state."
