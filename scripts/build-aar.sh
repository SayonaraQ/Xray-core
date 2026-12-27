#!/usr/bin/env bash
# Build libXray.aar from the prepared (patched) sources.
# Usage: build-aar.sh WORKDIR OUTDIR   (WORKDIR is the result of prepare.sh)
# Needs ANDROID_HOME with NDK $NDK_VERSION and at least one platform.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
work=$(cd "${1:?usage: build-aar.sh WORKDIR OUTDIR}" && pwd); mkdir -p "${2:?usage: build-aar.sh WORKDIR OUTDIR}"; out=$(cd "$2" && pwd)
. "$root/versions.env"
sdk=${ANDROID_HOME:-$HOME/Android/sdk}
[ -d "$sdk/ndk/$NDK_VERSION" ] || { echo "build-aar: NDK $NDK_VERSION not found in $sdk" >&2; exit 1; }
cache=${NC_CACHE:-$HOME/.cache/nullcore-xray}; mkdir -p "$cache/mod" "$cache/build" "$cache/gopath"

# The libXray build script passes its own -ldflags, so the build id goes into the source.
core="$work/Xray-core/core/core.go"; id="nc.$NC_REV-${XRAY_SHA:0:7}"
sed -i -E "s/^(\tbuild +)= \".*\"/\1= \"$id\"/" "$core"
grep -q "\"$id\"" "$core" || { echo "build-aar: cannot set the build id in core.go" >&2; exit 1; }

image="nullcore-builder:$(cat "$root/scripts/builder.Dockerfile" <(echo "$GO_IMAGE") | sha256sum | cut -c1-12)"
docker image inspect "$image" > /dev/null 2>&1 ||
  docker build -q -t "$image" --build-arg GO_IMAGE="$GO_IMAGE" - < "$root/scripts/builder.Dockerfile"
docker run --rm -u "$(id -u):$(id -g)" -e HOME=/tmp -e GOPATH=/cache/gopath -e GOMODCACHE=/cache/mod -e GOCACHE=/cache/build \
  -e PATH=/cache/gopath/bin:/usr/local/go/bin:/usr/bin:/bin \
  -e ANDROID_HOME=/sdk -e ANDROID_NDK_HOME="/sdk/ndk/$NDK_VERSION" \
  -e LIBXRAY_ANDROID_API="$ANDROID_API" -e LIBXRAY_GOMOBILE_VERSION="$GOMOBILE_VERSION" \
  -v "$cache:/cache" -v "$sdk:/sdk:ro" -v "$work:/work" -w /work/libXray "$image" python3 build/main.py android local
mv "$work/libXray/libXray.aar" "$out/libXray.aar"; rm -f "$work/libXray/libXray-sources.jar"
echo "built libXray.aar"
