#!/usr/bin/env bash
# Build the Remnawave node image with a core from our release. The node source is used unchanged.
# Usage: build-node-image.sh NODE_TAG CORE_TAG   e.g. build-node-image.sh 3.4.6 v26.12.22-nc.1
set -euo pipefail
node=${1:?usage: build-node-image.sh NODE_TAG CORE_TAG}; core=${2:?usage: build-node-image.sh NODE_TAG CORE_TAG}
image="nullcore/node:$node-${core##*-}"
src=$(mktemp -d); trap 'rm -rf "$src"' EXIT
git clone -q --depth 1 --branch "$node" https://github.com/remnawave/node.git "$src"
docker build -q -t "$image" -f "$src/docker/Dockerfile" \
  --build-arg UPSTREAM_REPO=SayonaraQ --build-arg XRAY_CORE_VERSION="$core" "$src"
want="Xray $(sed 's/^v//; s/-nc.*//' <<<"$core") "
got=$(docker run --rm --entrypoint /usr/local/bin/rw-core "$image" version | head -1)
case "$got" in "$want"*"${core##*-}-"*) echo "built $image: $got" ;; *) echo "unexpected core in $image: $got" >&2; exit 1 ;; esac
