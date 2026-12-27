#!/usr/bin/env bash
# Build release archives with the same names, layout and checksums as upstream.
# Usage: build-linux.sh WORKDIR OUTDIR   (WORKDIR is the result of prepare.sh)
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
work=$(cd "${1:?usage: build-linux.sh WORKDIR OUTDIR}" && pwd); mkdir -p "${2:?usage: build-linux.sh WORKDIR OUTDIR}"; out=$(cd "$2" && pwd)
. "$root/versions.env"
cache=${NC_CACHE:-$HOME/.cache/nullcore-xray}; mkdir -p "$cache/mod" "$cache/build"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
id="nc.$NC_REV-${XRAY_SHA:0:7}"

"$root/scripts/fetch-geo.sh" "$tmp/geo"

build() { # GOARCH archive-name
  mkdir "$tmp/$2"
  docker run --rm -u "$(id -u):$(id -g)" -e HOME=/tmp -e GOFLAGS=-mod=readonly \
    -e CGO_ENABLED=0 -e GOOS=linux -e GOARCH="$1" -e GOMODCACHE=/cache/mod -e GOCACHE=/cache/build \
    -v "$cache:/cache" -v "$work/Xray-core:/src:ro" -v "$tmp/$2:/out" -w /src "$GO_IMAGE" \
    go build -o /out/xray -trimpath -buildvcs=false -gcflags=all=-l=4 \
      -ldflags="-X github.com/xtls/xray-core/core.build=$id -s -w -buildid=" ./main
  cp "$tmp/geo/"*.dat "$work/Xray-core/LICENSE" "$tmp/$2/"
  cat > "$tmp/$2/README.md" <<EOF
Xray-core $XRAY_TAG, build $id. License: MPL-2.0, see LICENSE.
Source: https://github.com/XTLS/Xray-core/tree/$XRAY_TAG
Our patches and build scripts: https://github.com/SayonaraQ/Xray-core/tree/$XRAY_TAG-nc.$NC_REV
EOF
  python3 -I "$root/scripts/pack.py" "$tmp/$2" "$out/$2.zip"
  ( cd "$out" && rm -f "$2.zip.dgst" && for m in md5 sha1 sha256 sha512; do
      openssl dgst -$m "./$2.zip" | sed 's/([^)]*)//g' >> "$2.zip.dgst"; done )
  echo "built $2.zip"
}
build amd64 Xray-linux-64 & a=$!
build arm64 Xray-linux-arm64-v8a & b=$!
rc=0; wait $a || rc=1; wait $b || rc=1; exit $rc
