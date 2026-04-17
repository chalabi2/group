# Changelog

All notable changes to this repository will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Initial extraction of the `x/group` module from
  [`cosmos/cosmos-sdk@release/v0.50.x`](https://github.com/cosmos/cosmos-sdk/tree/release/v0.50.x)
  into a standalone repository.
- `LICENSE` (Apache 2.0), `NOTICE`, `README.md`, `INTEGRATION.md`,
  `SECURITY.md`, `CHANGELOG.md`, `MODULE_SPEC.md`.
- Makefile with `proto-gen`, `proto-lint`, `proto-format`, `lint`, `test`,
  `test-coverage`, `local-image`, `ictest`, `quint-*` targets.
- GitHub Actions workflows for `test`, `lint`, `govulncheck`, `e2e`, `quint`.
- `.golangci.yml` config.
- `buf.yaml` / `buf.gen.yaml` for proto codegen.
- `simapp/` — minimal Cosmos SDK reference application exposing
  `groupd` binary for interchaintest.
- `simapp/Dockerfile` — reproducible groupd image (tag `chalabi2/groupd:local`).
- `e2e/` — interchaintest-based end-to-end suite with three initial
  scenarios: group lifecycle, rejection, proposal withdrawal.
- `e2e/helpers/` — typed CLI helpers (CreateGroup, CreateGroupPolicy,
  SubmitGroupProposal, VoteGroupProposal, ExecGroupProposal,
  WithdrawProposal, QueryGroupInfo, QueryProposal).
- `specs/quint/` — machine-checkable formal specification:
  - `types.qnt`: data types (Member, Policy, Proposal, Vote, etc.).
  - `state.qnt`: state variables and pure helpers.
  - `tally.qnt`: decision-policy evaluation (PASS / FAIL / PENDING).
  - `messages.qnt`: state-transition actions for every `Msg*`.
  - `invariants.qnt`: safety invariants.
  - `group.qnt`: top-level module with `init` and `step`.
  - `tests.qnt`: deterministic scenario tests (`quint test`).
  - `README.md`: usage and mapping to Go source.

### Changed

- Go import paths rewritten from `github.com/cosmos/cosmos-sdk/x/group[/*]`
  to `github.com/chalabi2/group[/*]`.
- Proto `option go_package` rewritten to `github.com/chalabi2/group`.
- `go_import` in `proto/cosmos/group/module/v1/module.proto` rewritten to
  `github.com/chalabi2/group`.

### Unchanged (backwards-compatibility invariants)

- Proto package: `cosmos.group.v1`, `cosmos.group.module.v1`.
- Message URLs: `/cosmos.group.v1.*`.
- `ModuleName = "group"`, `StoreKey = "group"`.
- Every store key prefix byte in `keys.go`.
- Genesis state wire format.
- Consensus version and `migrations/v2/` migration.
