#!/usr/bin/env bash
# Run the tests of the packages we depend on: Xray-core's own ones and those of the libXray wrapper
# with our patches, one container per package group.
# Two groups of app/dns tests need public DNS over QUIC and working IPv6. They run only with
# NC_NETWORK_TESTS=1. The DNS-over-HTTPS tests also use the network and always run: clients depend on it.
# Usage: test-core.sh WORKDIR
set -uo pipefail
root=$(cd "$(dirname "$0")/.." && pwd); work=$(cd "${1:?usage: test-core.sh WORKDIR}" && pwd)
. "$root/versions.env"
cache=${NC_CACHE:-$HOME/.cache/nullcore-xray}; mkdir -p "$cache/mod" "$cache/build"
"$root/scripts/fetch-geo.sh" "$work/Xray-core/resources" || exit 1
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
skip=; [ "${NC_NETWORK_TESTS:-0}" = 1 ] || skip="-skip ^TestQUICNameServer|WithIPv6Override$"
groups=(./proxy/tun/... ./proxy/vless/... ./transport/internet/reality/... ./transport/internet/splithttp/... ./transport/internet/hysteria/... "./proxy/dns/... ./app/dns/... ./app/router/... ./app/observatory/...")
pids=(); i=0
for g in "${groups[@]}"; do
  docker run --rm --cpus 4 -u "$(id -u):$(id -g)" -e HOME=/tmp -e GOFLAGS=-mod=readonly \
    -e GOMODCACHE=/cache/mod -e GOCACHE=/cache/build -v "$cache:/cache" -v "$work/Xray-core:/src:ro" -w /src \
    "$GO_IMAGE" go test -timeout 100s $skip $g > "$tmp/$i" 2>&1 & pids+=($!); i=$((i+1))
done
groups+=("libXray: . ./xray ./dns ./controller")
docker run --rm --cpus 4 -u "$(id -u):$(id -g)" -e HOME=/tmp -e GOFLAGS=-mod=readonly \
  -e GOMODCACHE=/cache/mod -e GOCACHE=/cache/build -v "$cache:/cache" -v "$work:/src:ro" -w /src/libXray \
  "$GO_IMAGE" sh -c 'cp go.mod go.sum /tmp/ && go mod edit -replace=github.com/xtls/xray-core=/src/Xray-core /tmp/go.mod &&
    go test -modfile=/tmp/go.mod -timeout 100s . ./xray ./dns ./controller' > "$tmp/$i" 2>&1 & pids+=($!)
rc=0
for n in "${!pids[@]}"; do wait "${pids[$n]}" || { rc=1; echo "FAILED: ${groups[$n]}"; }; grep -E '^(ok|FAIL|---|panic)' "$tmp/$n"; done
[ $rc = 0 ] && echo "test-core: PASS" || echo "test-core: FAIL"; exit $rc
