# Integration Guide

This document describes how to migrate a Cosmos SDK chain from
`github.com/cosmos/cosmos-sdk/x/group` to `github.com/chalabi2/group`.

The switch is a pure Go-import rename — no state migration, no new store
keys, no proto-wire changes.

## Preconditions

- Your chain is on Cosmos SDK `v0.50.x`.
- You currently import `github.com/cosmos/cosmos-sdk/x/group[/...]`
  somewhere in your `app/` wiring.

## Step 1 — Update imports

```bash
# Anywhere in your chain repository:
grep -rl 'github.com/cosmos/cosmos-sdk/x/group' --include='*.go' | \
  xargs sed -i.bak 's|github.com/cosmos/cosmos-sdk/x/group|github.com/chalabi2/group|g'

# Also rewrite any *.proto that imports cosmos/group/*.proto — not needed
# if you only consume generated types, but required if you embed group
# messages in your own proto.
```

The sed handles every sub-path:

| Old                                                    | New                                         |
| ------------------------------------------------------ | ------------------------------------------- |
| `.../x/group`                                          | `.../chalabi2/group`                        |
| `.../x/group/keeper`                                   | `.../chalabi2/group/keeper`                 |
| `.../x/group/module`                                   | `.../chalabi2/group/module`                 |
| `.../x/group/client/cli`                               | `.../chalabi2/group/client/cli`             |
| `.../x/group/errors`                                   | `.../chalabi2/group/errors`                 |
| `.../x/group/migrations/v2`                            | `.../chalabi2/group/migrations/v2`          |
| `.../x/group/simulation`                               | `.../chalabi2/group/simulation`             |
| `.../x/group/testutil`                                 | `.../chalabi2/group/testutil`               |

## Step 2 — Update `go.mod`

Add the new module as a direct dependency:

```
require (
    github.com/chalabi2/group v0.50.x.y
)
```

Then run:

```bash
go mod tidy
```

`go mod tidy` will remove the transitive-only reference to
`github.com/cosmos/cosmos-sdk/x/group` once nothing imports it.

**Note:** the `x/group` package is still shipped inside
`github.com/cosmos/cosmos-sdk`; replacing it with the standalone module
does not remove it from the SDK dependency tree — only from your own
source.

## Step 3 — Verify

```bash
go build ./...
go test ./...
```

At runtime, the chain continues to read and write under the same store
key (`group`) with identical prefix bytes, so existing state is preserved
byte-for-byte across the upgrade.

## Sanity checks

- **Proto type URLs unchanged:** `/cosmos.group.v1.MsgSubmitProposal` etc.
  If you have CLI scripts or front-ends that sign messages by type URL,
  they continue to work.
- **ModuleName / StoreKey unchanged:** `"group"` in both cases.
- **Consensus version unchanged:** `ConsensusVersion = 2`; v1→v2 migration
  ships in `migrations/v2/` and runs only once.

## Rolling forward to a newer SDK

When upstream SDK cuts a new minor release, the `main` branch of this
repo tracks it. Pin a specific tag (e.g. `v0.50.14`) for production
chains; don't pin `main`.

## Troubleshooting

### "package x/group is not in std" after renaming imports

Run `go mod tidy` — the cached transitive reference needs clearing.

### Two copies of `x/group` in `go.sum`

Expected and harmless. Your `go.mod` imports `chalabi2/group`; the SDK's
internal `x/group` is still built as part of the SDK tree but nothing in
your app imports it.

If you want to eliminate the second copy entirely, wait for SDK v0.52.x
which drops `x/group` from the default build.
