#!/usr/bin/make -f

# Makefile for github.com/chalabi2/group — standalone Cosmos SDK x/group module.
#
# Targets of interest for contributors:
#   make build           - build the standalone-module code (no binary produced)
#   make build-simapp    - build the simapp/ groupd reference binary
#   make test            - run Go unit tests across the module
#   make test-coverage   - run unit tests with coverage.txt output
#   make tidy            - `go mod tidy` every module in the tree
#   make local-image     - build docker image chalabi2/groupd:local (needs docker)
#   make ictest          - run every interchaintest scenario under e2e/
#   make lint            - run golangci-lint
#   make proto-gen       - regenerate .pb.go files from proto/
#   make quint-verify    - run all Quint spec checks

PROJECT_NAME := group
GITHUB_ORG   := chalabi2
DOCKER       := $(shell which docker)
DOCKER_BUF   := $(DOCKER) run --rm -v $(CURDIR):/workspace --workdir /workspace bufbuild/buf:1.34.0

########################################
### Build                             ###
########################################

.PHONY: build build-simapp
build:
	@echo "--> Building module"
	@go build ./...

build-simapp:
	@echo "--> Building simapp/groupd"
	@cd simapp && go build -o $(CURDIR)/build/groupd ./cmd/groupd

########################################
### Test                              ###
########################################

.PHONY: test test-coverage test-race vet tidy
test:
	@echo "--> Running unit tests"
	@go test -mod=readonly ./...

test-coverage:
	@echo "--> Running unit tests with coverage"
	@go test -mod=readonly -race -coverprofile=coverage.txt -covermode=atomic ./...

test-race:
	@echo "--> Running unit tests with race detector"
	@go test -mod=readonly -race ./...

vet:
	@echo "--> Running go vet"
	@go vet ./...

tidy:
	@echo "--> go mod tidy (root)"
	@go mod tidy
	@echo "--> go mod tidy (simapp)"
	@cd simapp && go mod tidy
	@echo "--> go mod tidy (e2e)"
	@cd e2e && go mod tidy

########################################
### Docker image (groupd)             ###
########################################

.PHONY: local-image
local-image:
	@echo "--> Building local groupd docker image"
	@$(DOCKER) build -t $(GITHUB_ORG)/groupd:local -f simapp/Dockerfile .

########################################
### Interchaintest (e2e)              ###
########################################

.PHONY: ictest ictest-lifecycle ictest-rejection ictest-withdraw
ictest: ictest-lifecycle ictest-rejection ictest-withdraw

ictest-lifecycle:
	@echo "--> interchaintest: group lifecycle"
	@cd e2e && go test -v -timeout 30m -run TestGroupLifecycle ./...

ictest-rejection:
	@echo "--> interchaintest: proposal rejection"
	@cd e2e && go test -v -timeout 30m -run TestGroupRejection ./...

ictest-withdraw:
	@echo "--> interchaintest: proposal withdrawal"
	@cd e2e && go test -v -timeout 30m -run TestGroupWithdraw ./...

########################################
### Lint                              ###
########################################

.PHONY: lint lint-fix govulncheck
lint:
	@echo "--> Running golangci-lint"
	@golangci-lint run ./... --timeout=10m

lint-fix:
	@echo "--> Running golangci-lint --fix"
	@golangci-lint run ./... --timeout=10m --fix

govulncheck:
	@echo "--> Running govulncheck"
	@go run golang.org/x/vuln/cmd/govulncheck@latest ./...

########################################
### Protobuf                          ###
########################################

.PHONY: proto-gen proto-lint proto-format
proto-gen:
	@echo "--> Regenerating .pb.go from proto/"
	@./scripts/protocgen.sh

proto-lint:
	@echo "--> Linting proto files"
	@$(DOCKER_BUF) lint proto/

proto-format:
	@echo "--> Formatting proto files"
	@$(DOCKER_BUF) format -w proto/

########################################
### Quint formal spec                 ###
########################################

QUINT := quint

.PHONY: quint-typecheck quint-test quint-verify
quint-typecheck:
	@echo "--> Typechecking Quint specs"
	@$(QUINT) typecheck specs/quint/group.qnt

quint-test:
	@echo "--> Running Quint tests"
	@$(QUINT) test specs/quint/tests.qnt

quint-verify: quint-typecheck quint-test
	@echo "--> Quint specs verified"
