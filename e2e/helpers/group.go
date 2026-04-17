// Package helpers provides typed CLI wrappers for the cosmos.group.v1
// Msg* surface. They use interchaintest's built-in node.ExecTx and
// node.QueryContract primitives so test authors can write scenarios
// without pasting argv slices everywhere.
package helpers

import (
	"context"
	"encoding/json"
	"fmt"
	"testing"

	"github.com/strangelove-ventures/interchaintest/v8/chain/cosmos"
	"github.com/strangelove-ventures/interchaintest/v8/ibc"
	"github.com/stretchr/testify/require"
)

// -----------------------------------------------------------------------
// Types for JSON payloads fed to the CLI.
// -----------------------------------------------------------------------

// MemberJSON matches the structure expected by `groupd tx group
// create-group <admin> <metadata> <members-json>`.
type MemberJSON struct {
	Members []Member `json:"members"`
}

type Member struct {
	Address  string `json:"address"`
	Weight   string `json:"weight"`
	Metadata string `json:"metadata"`
}

// DecisionPolicyThresholdJSON is the on-disk form of a
// ThresholdDecisionPolicy. We wrap it in a struct the CLI expects.
type DecisionPolicyThresholdJSON struct {
	Type               string `json:"@type"`
	Threshold          string `json:"threshold"`
	VotingPeriod       string `json:"windows.voting_period"`
	MinExecutionPeriod string `json:"windows.min_execution_period"`
}

// -----------------------------------------------------------------------
// CLI helpers.
// -----------------------------------------------------------------------

// CreateGroup calls `groupd tx group create-group`.
func CreateGroup(
	ctx context.Context, t *testing.T, chain *cosmos.CosmosChain,
	admin ibc.Wallet, members []Member, metadata string,
) (uint64, error) {
	t.Helper()
	payload := MemberJSON{Members: members}
	b, err := json.Marshal(payload)
	require.NoError(t, err)

	// Write the members file inside the node's home and pass its path.
	node := chain.FullNodes[0]
	if node == nil {
		node = chain.Validators[0]
	}
	if err := node.WriteFile(ctx, b, "members.json"); err != nil {
		return 0, fmt.Errorf("write members.json: %w", err)
	}

	_, err = node.ExecTx(ctx, admin.KeyName(),
		"group", "create-group", admin.FormattedAddress(), metadata, node.HomeDir()+"/members.json",
	)
	if err != nil {
		return 0, err
	}

	// Most recent group id = the one we just created (tests use fresh chains).
	return QueryLatestGroupID(ctx, t, chain)
}

// CreateGroupPolicy calls `groupd tx group create-group-policy` with a
// threshold decision policy.
func CreateGroupPolicy(
	ctx context.Context, t *testing.T, chain *cosmos.CosmosChain,
	admin ibc.Wallet, groupID uint64,
	threshold string, votingPeriod string, minExecPeriod string, metadata string,
) (string, error) {
	t.Helper()
	node := chain.Validators[0]

	dp := map[string]any{
		"@type":     "/cosmos.group.v1.ThresholdDecisionPolicy",
		"threshold": threshold,
		"windows": map[string]string{
			"voting_period":        votingPeriod,
			"min_execution_period": minExecPeriod,
		},
	}
	b, err := json.Marshal(dp)
	require.NoError(t, err)
	if err := node.WriteFile(ctx, b, "policy.json"); err != nil {
		return "", err
	}

	_, err = node.ExecTx(ctx, admin.KeyName(),
		"group", "create-group-policy",
		admin.FormattedAddress(),
		fmt.Sprintf("%d", groupID),
		metadata,
		node.HomeDir()+"/policy.json",
	)
	if err != nil {
		return "", err
	}

	return QueryFirstPolicyAddress(ctx, t, chain, groupID)
}

// SubmitGroupProposal calls `groupd tx group submit-proposal`.
func SubmitGroupProposal(
	ctx context.Context, t *testing.T, chain *cosmos.CosmosChain,
	proposer ibc.Wallet, policyAddr, proposalPath, metadata string,
) (uint64, error) {
	t.Helper()
	node := chain.Validators[0]
	_, err := node.ExecTx(ctx, proposer.KeyName(),
		"group", "submit-proposal", proposalPath,
		"--from", proposer.KeyName(),
	)
	if err != nil {
		return 0, err
	}
	return QueryLatestProposalID(ctx, t, chain)
}

// VoteGroupProposal calls `groupd tx group vote <proposal-id> <voter> <option>`.
func VoteGroupProposal(
	ctx context.Context, t *testing.T, chain *cosmos.CosmosChain,
	voter ibc.Wallet, proposalID uint64, option, metadata string,
) error {
	t.Helper()
	node := chain.Validators[0]
	_, err := node.ExecTx(ctx, voter.KeyName(),
		"group", "vote",
		fmt.Sprintf("%d", proposalID),
		voter.FormattedAddress(),
		option, metadata,
	)
	return err
}

// ExecGroupProposal calls `groupd tx group exec <proposal-id>`.
func ExecGroupProposal(
	ctx context.Context, t *testing.T, chain *cosmos.CosmosChain,
	executor ibc.Wallet, proposalID uint64,
) error {
	t.Helper()
	node := chain.Validators[0]
	_, err := node.ExecTx(ctx, executor.KeyName(),
		"group", "exec", fmt.Sprintf("%d", proposalID),
	)
	return err
}

// WithdrawProposal calls `groupd tx group withdraw-proposal`.
func WithdrawProposal(
	ctx context.Context, t *testing.T, chain *cosmos.CosmosChain,
	proposer ibc.Wallet, proposalID uint64,
) error {
	t.Helper()
	node := chain.Validators[0]
	_, err := node.ExecTx(ctx, proposer.KeyName(),
		"group", "withdraw-proposal",
		fmt.Sprintf("%d", proposalID),
		proposer.FormattedAddress(),
	)
	return err
}

// -----------------------------------------------------------------------
// Query helpers. These shell out through the chain's query CLI.
// -----------------------------------------------------------------------

// QueryLatestGroupID returns the largest group id currently known.
func QueryLatestGroupID(ctx context.Context, t *testing.T, chain *cosmos.CosmosChain) (uint64, error) {
	t.Helper()
	node := chain.Validators[0]
	raw, _, err := node.ExecQuery(ctx, "group", "groups", "--limit", "1000", "--output", "json")
	if err != nil {
		return 0, err
	}
	var out struct {
		Groups []struct {
			ID string `json:"id"`
		} `json:"groups"`
	}
	if err := json.Unmarshal(raw, &out); err != nil {
		return 0, err
	}
	var max uint64
	for _, g := range out.Groups {
		var id uint64
		fmt.Sscanf(g.ID, "%d", &id)
		if id > max {
			max = id
		}
	}
	return max, nil
}

// QueryFirstPolicyAddress returns the first policy address attached to
// the given group.
func QueryFirstPolicyAddress(ctx context.Context, t *testing.T, chain *cosmos.CosmosChain, groupID uint64) (string, error) {
	t.Helper()
	node := chain.Validators[0]
	raw, _, err := node.ExecQuery(ctx, "group", "group-policies-by-group",
		fmt.Sprintf("%d", groupID), "--output", "json",
	)
	if err != nil {
		return "", err
	}
	var out struct {
		GroupPolicies []struct {
			Address string `json:"address"`
		} `json:"group_policies"`
	}
	if err := json.Unmarshal(raw, &out); err != nil {
		return "", err
	}
	if len(out.GroupPolicies) == 0 {
		return "", fmt.Errorf("no policies attached to group %d", groupID)
	}
	return out.GroupPolicies[0].Address, nil
}

// QueryLatestProposalID returns the greatest proposal id currently
// known to the chain.
func QueryLatestProposalID(ctx context.Context, t *testing.T, chain *cosmos.CosmosChain) (uint64, error) {
	t.Helper()
	node := chain.Validators[0]
	raw, _, err := node.ExecQuery(ctx, "group", "proposals-by-group-policy",
		"--output", "json",
	)
	if err != nil {
		return 0, err
	}
	var out struct {
		Proposals []struct {
			ID string `json:"id"`
		} `json:"proposals"`
	}
	if err := json.Unmarshal(raw, &out); err != nil {
		return 0, err
	}
	var max uint64
	for _, p := range out.Proposals {
		var id uint64
		fmt.Sscanf(p.ID, "%d", &id)
		if id > max {
			max = id
		}
	}
	return max, nil
}

// QueryProposal returns the proposal with the given id, decoded as a
// generic JSON map so scenarios can assert on whatever field they need.
func QueryProposal(
	ctx context.Context, t *testing.T, chain *cosmos.CosmosChain, proposalID uint64,
) (map[string]any, error) {
	t.Helper()
	node := chain.Validators[0]
	raw, _, err := node.ExecQuery(ctx, "group", "proposal",
		fmt.Sprintf("%d", proposalID), "--output", "json",
	)
	if err != nil {
		return nil, err
	}
	var out map[string]any
	if err := json.Unmarshal(raw, &out); err != nil {
		return nil, err
	}
	return out, nil
}

// QueryGroupInfo returns the GroupInfo JSON for a given group id.
func QueryGroupInfo(
	ctx context.Context, t *testing.T, chain *cosmos.CosmosChain, groupID uint64,
) (map[string]any, error) {
	t.Helper()
	node := chain.Validators[0]
	raw, _, err := node.ExecQuery(ctx, "group", "group-info",
		fmt.Sprintf("%d", groupID), "--output", "json",
	)
	if err != nil {
		return nil, err
	}
	var out map[string]any
	if err := json.Unmarshal(raw, &out); err != nil {
		return nil, err
	}
	return out, nil
}
