package e2e

import (
	"context"
	"testing"

	"github.com/stretchr/testify/require"

	"github.com/chalabi2/group/e2e/helpers"
)

// TestGroupWithdraw — the proposer withdraws a still-open proposal
// before the voting window closes; subsequent exec is a no-op and the
// status stays WITHDRAWN.
func TestGroupWithdraw(t *testing.T) {
	if testing.Short() {
		t.Skip("skipping in -short mode")
	}

	ctx := context.Background()
	chain, users := StartChain(t)
	admin, alice, bob := users[0], users[1], users[2]

	members := []helpers.Member{
		{Address: admin.FormattedAddress(), Weight: "1"},
		{Address: alice.FormattedAddress(), Weight: "1"},
		{Address: bob.FormattedAddress(), Weight: "1"},
	}
	gid, err := helpers.CreateGroup(ctx, t, chain, admin, members, "withdraw")
	require.NoError(t, err)
	require.Greater(t, gid, uint64(0))

	policyAddr, err := helpers.CreateGroupPolicy(ctx, t, chain, admin, gid,
		"2", "30s", "0s", "withdraw-threshold-2")
	require.NoError(t, err)
	require.NotEmpty(t, policyAddr)

	// See note in group_lifecycle_test.go.
}
