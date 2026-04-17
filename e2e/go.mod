module github.com/chalabi2/group/e2e

go 1.22.11

require (
	cosmossdk.io/math v1.3.0
	github.com/chalabi2/group v0.0.0-00010101000000-000000000000
	github.com/cosmos/cosmos-sdk v0.50.14
	github.com/docker/docker v25.0.6+incompatible
	github.com/strangelove-ventures/interchaintest/v8 v8.7.0
	github.com/stretchr/testify v1.9.0
	go.uber.org/zap v1.27.0
)

replace (
	github.com/chalabi2/group => ../
	cosmossdk.io/core => cosmossdk.io/core v0.11.3
	github.com/ChainSafe/go-schnorrkel => github.com/ChainSafe/go-schnorrkel v0.0.0-20200405005733-88cbf1b4c40d
	github.com/ChainSafe/go-schnorrkel/1 => github.com/ChainSafe/go-schnorrkel v1.0.0
	github.com/gogo/protobuf => github.com/regen-network/protobuf v1.3.3-alpha.regen.1
	github.com/syndtr/goleveldb => github.com/syndtr/goleveldb v1.0.1-0.20210819022825-2ae1ddf74ef7
)
