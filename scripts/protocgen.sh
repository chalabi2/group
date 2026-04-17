#!/usr/bin/env bash
# Regenerate *.pb.go files under github.com/chalabi2/group from proto/ sources.
#
# Runs buf + protoc-gen-gocosmos + protoc-gen-grpc-gateway inside the
# bufbuild/buf docker image, then rewrites any remaining cosmos-sdk/x/group
# references to the new standalone import path.

set -euo pipefail

REPO_ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$REPO_ROOT"

if ! command -v docker >/dev/null; then
  echo "docker is required for proto-gen (uses bufbuild/buf image)" >&2
  exit 1
fi

BUF_IMAGE=bufbuild/buf:1.34.0

# 1. Run buf generate in a throwaway container.
docker run --rm \
  -v "$REPO_ROOT:/workspace" \
  --workdir /workspace/proto \
  "$BUF_IMAGE" generate

# 2. Move generated code into place. buf.gen.yaml writes under ./out/.
if [ -d ./proto/out/github.com/chalabi2/group ]; then
  cp -r ./proto/out/github.com/chalabi2/group/. ./
  rm -rf ./proto/out
fi

# 3. Sanity: no stale upstream import paths slipped through.
if grep -RIn "github.com/cosmos/cosmos-sdk/x/group" \
     --include='*.go' --include='*.proto' . ; then
  echo "error: stale cosmos-sdk/x/group imports remain after codegen" >&2
  exit 1
fi

echo "proto-gen: OK"
