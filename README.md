# `group` — Standalone Cosmos SDK `x/group` module

[![License: Apache 2.0](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)

A community-maintained, open-source fork of the Cosmos SDK `x/group` module,
extracted so it can live and evolve outside of `github.com/cosmos/cosmos-sdk`.

The `x/group` module lets a chain create on-chain groups (similar to
multisigs with updatable members and thresholds) and execute arbitrary
messages on behalf of those groups based on configurable decision policies.
It's the backbone for on-chain DAOs and permissioned governance on many
Cosmos chains.

## Why this repo exists

Upstream `cosmos/cosmos-sdk` deprecated `x/group` in its main branch and
relocated it to a commercially-licensed "enterprise" directory. The
originally-promised `github.com/cosmos/cosmos-sdk-legacy` destination is
empty and archived. This repository picks up the Apache-licensed `x/group`
source from the SDK's `release/v0.50.x` branch and maintains it as a
standalone Go module.

## Backwards compatibility

This module is **drop-in backwards compatible** with the Cosmos SDK's
`x/group` module:

- `ModuleName`, `StoreKey`, and every byte of every store-key prefix are
  unchanged.
- Proto package remains `cosmos.group.v1` / `cosmos.group.module.v1`. All
  `Msg` and event type URLs are identical (`/cosmos.group.v1.*`).
- Genesis state format is identical.
- The v1→v2 consensus migration ships verbatim in `migrations/v2/`.

Chains migrating from `github.com/cosmos/cosmos-sdk/x/group` change only
their Go import paths. See [`INTEGRATION.md`](INTEGRATION.md).

## Installation

```bash
go get github.com/chalabi2/group
```

Minimal app wiring:

```go
import (
    "github.com/chalabi2/group"
    groupkeeper "github.com/chalabi2/group/keeper"
    groupmodule "github.com/chalabi2/group/module"
)

// in your app struct:
GroupKeeper groupkeeper.Keeper

// in your app constructor:
groupConfig := group.DefaultConfig()
// optional: groupConfig.MaxMetadataLen = 2048
app.GroupKeeper = groupkeeper.NewKeeper(
    keys[group.StoreKey],
    appCodec,
    app.MsgServiceRouter(),
    app.AccountKeeper,
    groupConfig,
)

// register the module with the SDK module manager:
groupmodule.NewAppModule(appCodec, app.GroupKeeper, app.AccountKeeper, app.BankKeeper, app.interfaceRegistry)
```

## SDK version support

| Branch              | Cosmos SDK version | Status       |
| ------------------- | ------------------ | ------------ |
| `main`              | Latest stable      | Experimental |
| `release/v0.50.x`   | v0.50.x            | Supported    |
| `release/v0.52.x`   | v0.52.x            | Planned      |
| `release/v0.53.x`   | v0.53.x            | Planned      |

Initial release targets SDK `v0.50.x` (this tree is based on
`cosmos/cosmos-sdk@release/v0.50.x`).

## Documentation

- [`MODULE_SPEC.md`](MODULE_SPEC.md) — full on-chain specification
  (state, messages, events, pruning, tally semantics). Inherited from the
  upstream SDK and preserved here verbatim.
- [`INTEGRATION.md`](INTEGRATION.md) — drop-in migration guide for chains
  currently using `github.com/cosmos/cosmos-sdk/x/group`.
- [`specs/quint/`](specs/quint/) — machine-checkable formal specification
  in Quint: safety invariants, decision-policy tally semantics, and
  executable scenario tests.
- [`CHANGELOG.md`](CHANGELOG.md) — release history.
- [`SECURITY.md`](SECURITY.md) — responsible disclosure policy.
- External reference: [Cosmos SDK docs](https://docs.cosmos.network/v0.50/build/modules/group).

## Testing

The module is tested at three levels:

1. **Go unit tests** (`make test`) — keeper, types, and migration logic.
2. **Interchaintest end-to-end** (`make local-image && make ictest`) —
   boots a single-validator chain running `simapp/` in Docker and exercises
   real `Msg*` flows: group creation, policy creation, voting, execution,
   rejection, and withdrawal. See [`e2e/`](e2e/).
3. **Quint formal specification** (`make quint-verify`) — a machine-checked
   model of the state machine plus safety invariants. See
   [`specs/quint/`](specs/quint/).

Coverage on unit tests is reported through the `test` CI workflow.

## Building

This repository ships the SDK's generated `*.pb.go` files verbatim (with
import paths updated to the new Go module path), so the module builds
without a local proto toolchain:

```bash
go build ./...
go test ./...
```

To regenerate `.pb.go` files from the `proto/` tree:

```bash
make proto-gen
```

## License

Apache License 2.0. See [`LICENSE`](LICENSE) and [`NOTICE`](NOTICE).

## Attribution

This repository was initially seeded from the `x/group` and
`proto/cosmos/group` directories of
[`cosmos/cosmos-sdk@release/v0.50.x`](https://github.com/cosmos/cosmos-sdk/tree/release/v0.50.x).
All modifications made in this fork are tracked in [`CHANGELOG.md`](CHANGELOG.md).
