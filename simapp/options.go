package simapp

import (
	"path/filepath"

	"github.com/cosmos/cosmos-sdk/baseapp"
	servertypes "github.com/cosmos/cosmos-sdk/server/types"
	simtestutil "github.com/cosmos/cosmos-sdk/testutil/sims"
)

// EmptyAppOptions is a stub for simtestutil when callers don't pass
// real server.AppOptions (tests, genesis-time wiring, etc.).
type EmptyAppOptions = simtestutil.EmptyAppOptions

// DefaultNodeHome is the default `$HOME/.groupd` directory used by the
// reference binary. The real value is computed in `cmd/root.go` from
// the current user's home; this constant is the bare folder name.
const DefaultNodeHome = ".groupd"

// BaseAppOptions returns the default baseapp options applied to the
// reference groupd binary.
func BaseAppOptions(appOpts servertypes.AppOptions) []func(*baseapp.BaseApp) {
	return []func(*baseapp.BaseApp){
		// No custom options today; placeholder so the slice is importable
		// from cmd/ for future customization.
	}
}

// HomePath derives an absolute home path from a relative folder name.
func HomePath(relative string) string {
	abs, err := filepath.Abs(relative)
	if err != nil {
		return relative
	}
	return abs
}
