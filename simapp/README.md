# `simapp/` — reference chain for `github.com/chalabi2/group`

This subtree contains a minimal Cosmos SDK chain (binary `groupd`) that
wires in the standalone `x/group` module. It exists for two reasons:

1. **Interchaintest target.** The `e2e/` suite needs a runnable chain
   with this module enabled; `simapp/` is that chain. The Dockerfile in
   this directory produces the image `chalabi2/groupd:local` that the
   e2e tests launch.
2. **Onboarding example.** New chains adopting
   `github.com/chalabi2/group` can use this directory as a working
   reference for the app wiring, genesis, and keeper construction.

## Layout

```
simapp/
├── app.go              # full App struct, NewSimApp, ante wiring
├── app_config.go       # depinject app configuration (module list)
├── app_di.go           # depinject constructor
├── export.go           # validator-snapshot / export logic
├── genesis.go          # genesis wiring
├── options.go          # small helpers re-exported for cmd/
├── cmd/groupd/         # the `groupd` binary (cobra root + subcommands)
│   ├── main.go
│   ├── root.go         # classic (//go:build app_v1) path
│   ├── root_di.go      # depinject default path
│   ├── commands.go
│   └── testnet.go
├── params/             # EncodingConfig used by the classic root.go path
├── Dockerfile          # reproducible groupd image
└── go.mod              # separate Go module with `replace ../`
```

## Building

From the repo root:

```bash
# Binary only (on the host).
make build-simapp

# Docker image (chalabi2/groupd:local).
make local-image
```

Once the image is built, `make ictest` launches the e2e suite.

## Why a separate Go module?

`simapp/` pulls the full Cosmos SDK dependency tree — cometbft,
ibc-go, x/evidence, x/upgrade, etc. The root module
(`github.com/chalabi2/group`) is intentionally narrow: just the
keeper, types, and module wiring. Splitting the heavy deps into
`simapp/go.mod` keeps `go get github.com/chalabi2/group` lean for
downstream chains, since they already have their own simapp.

The `replace github.com/chalabi2/group => ../` in `simapp/go.mod`
ensures the simapp always builds against the in-tree module.
