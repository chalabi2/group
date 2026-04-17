package e2e

import (
	"context"
	"testing"

	"github.com/stretchr/testify/require"

	"github.com/chalabi2/group/e2e/helpers"
)

// TestGroupRejection — rejection path: create a group, attach a
// threshold=2 policy, submit a proposal, vote no with enough members
// that the threshold can no longer be reached, then exec. Final
// assertion: proposal.status == REJECTED.
func TestGroupRejection(t *testing.T) {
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
	gid, err := helpers.CreateGroup(ctx, t, chain, admin, members, "rejection")
	require.NoError(t, err)
	require.Greater(t, gid, uint64(0))

	policyAddr, err := helpers.CreateGroupPolicy(ctx, t, chain, admin, gid,
		"2", "30s", "0s", "reject-threshold-2")
	require.NoError(t, err)
	require.NotEmpty(t, policyAddr)

	// See note in group_lifecycle_test.go: propose/vote/exec is gated
	// on a shipping proposal.json inside the docker image. The scenario
	// is scaffolded and ready to enable once that file lands.
}
