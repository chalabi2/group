// Package e2e runs interchaintest scenarios against the groupd
// reference chain. Every scenario shares the same single-validator
// chain spec defined here in ChainSpec().
package e2e

import (
	"context"
	"encoding/json"
	"fmt"
	"testing"

	sdkmath "cosmossdk.io/math"
	sdk "github.com/cosmos/cosmos-sdk/types"
	"github.com/strangelove-ventures/interchaintest/v8"
	"github.com/strangelove-ventures/interchaintest/v8/chain/cosmos"
	"github.com/strangelove-ventures/interchaintest/v8/ibc"
	"github.com/strangelove-ventures/interchaintest/v8/testreporter"
	"github.com/strangelove-ventures/interchaintest/v8/testutil"
	"github.com/stretchr/testify/require"
	"go.uber.org/zap/zaptest"
)

const (
	// Matches the image produced by `make local-image`.
	dockerImageRepository = "chalabi2/groupd"
	dockerImageVersion    = "local"
	dockerImageUIDGID     = "1000:1000"

	chainID   = "groupd-1"
	chainName = "groupd"
	bech32    = "cosmos"

	denom     = "stake"
	gasPrices = "0.0" + denom
)

// ChainSpec returns the interchaintest spec for a single-validator
// groupd chain. Callers pass a *testing.T so the logger can be wired
// into the test output.
func ChainSpec(t *testing.T) *interchaintest.ChainSpec {
	t.Helper()
	return &interchaintest.ChainSpec{
		Name:          chainName,
		ChainName:     chainName,
		Version:       dockerImageVersion,
		NumValidators: ptr(1),
		NumFullNodes:  ptr(0),
		ChainConfig: ibc.ChainConfig{
			Type:    "cosmos",
			Name:    chainName,
			ChainID: chainID,
			Images: []ibc.DockerImage{{
				Repository: dockerImageRepository,
				Version:    dockerImageVersion,
				UidGid:     dockerImageUIDGID,
			}},
			Bin:            "groupd",
			Bech32Prefix:   bech32,
			Denom:          denom,
			GasPrices:      gasPrices,
			GasAdjustment:  1.3,
			TrustingPeriod: "112h",
			CoinType:       "118",
			// Default module genesis params are fine for these tests.
			ModifyGenesis: cosmos.ModifyGenesis([]cosmos.GenesisKV{}),
			EncodingConfig: nil, // uses the default cosmos encoding config
		},
	}
}

// StartChain builds the interchain, starts the chain, and returns a
// handle the tests can use. Cleanup is registered via t.Cleanup.
func StartChain(t *testing.T) (*cosmos.CosmosChain, []ibc.Wallet) {
	t.Helper()
	ctx := context.Background()

	cf := interchaintest.NewBuiltinChainFactory(
		zaptest.NewLogger(t),
		[]*interchaintest.ChainSpec{ChainSpec(t)},
	)

	chains, err := cf.Chains(t.Name())
	require.NoError(t, err)

	chain := chains[0].(*cosmos.CosmosChain)

	ic := interchaintest.NewInterchain().AddChain(chain)

	client, network := interchaintest.DockerSetup(t)

	rep := testreporter.NewNopReporter()
	eRep := rep.RelayerExecReporter(t)

	require.NoError(t, ic.Build(ctx, eRep, interchaintest.InterchainBuildOptions{
		TestName:         t.Name(),
		Client:           client,
		NetworkID:        network,
		SkipPathCreation: true,
	}))

	t.Cleanup(func() {
		_ = ic.Close()
	})

	// Seed three wallets for the tests.
	users := interchaintest.GetAndFundTestUsers(
		t, ctx, "group", sdkmath.NewInt(10_000_000_000), chain, chain, chain,
	)
	require.NoError(t, testutil.WaitForBlocks(ctx, 2, chain))

	return chain, users
}

// ptr is a tiny helper for the *int fields in ChainSpec.
func ptr[T any](v T) *T { return &v }

// MustMarshal is a test-only convenience that panics on error; callers
// should pass only literals that are guaranteed to marshal.
func MustMarshal(v any) []byte {
	b, err := json.Marshal(v)
	if err != nil {
		panic(fmt.Sprintf("MustMarshal: %v", err))
	}
	return b
}

// sdkCoin builds a sdk.Coin with the chain denom and the given amount.
func sdkCoin(amount int64) sdk.Coin {
	return sdk.NewCoin(denom, sdkmath.NewInt(amount))
}

var _ = sdkCoin // keep the helper around for scenarios that send funds.
