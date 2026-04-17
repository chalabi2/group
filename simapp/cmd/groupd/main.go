// Package main is the entry point for the `groupd` reference binary.
//
// `groupd` is a minimal Cosmos SDK chain that wires in the standalone
// github.com/chalabi2/group module. It exists solely as an
// interchaintest target and as an onboarding example for anyone
// integrating this module into their own chain.
package main

import (
	"fmt"
	"os"

	clientv2helpers "cosmossdk.io/client/v2/helpers"
	svrcmd "github.com/cosmos/cosmos-sdk/server/cmd"

	"github.com/chalabi2/group/simapp"
)

func main() {
	rootCmd := NewRootCmd()
	if err := svrcmd.Execute(rootCmd, clientv2helpers.EnvPrefix, simapp.DefaultNodeHome); err != nil {
		fmt.Fprintln(rootCmd.OutOrStderr(), err)
		os.Exit(1)
	}
}
