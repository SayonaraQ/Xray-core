#!/usr/bin/env bash
# Fetch the pinned Xray-core and libXray sources and apply our patches.
# Usage: prepare.sh WORKDIR   (WORKDIR must be absent or empty)
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
die() { echo "prepare: $*" >&2; exit 1; }
work=${1:?usage: prepare.sh WORKDIR}
. "${VERSIONS_FILE:-$root/versions.env}"
patches=${PATCH_DIR:-$root/patches}
xray_repo=${XRAY_REPO:-https://github.com/XTLS/Xray-core.git}
libxray_repo=${LIBXRAY_REPO:-https://github.com/XTLS/libXray.git}

[ -z "$(ls -A "$work" 2>/dev/null)" ] || die "$work is not empty"
mkdir -p "$work"; work=$(cd "$work" && pwd)

fetch() { # dir repo ref
  git init -q "$work/$1"
  git -C "$work/$1" fetch -q --depth 1 "$2" "$3" || die "cannot fetch $3 from $2"
  git -C "$work/$1" -c advice.detachedHead=false checkout -q FETCH_HEAD
}

fetch Xray-core "$xray_repo" "refs/tags/$XRAY_TAG:refs/tags/$XRAY_TAG"
got=$(git -C "$work/Xray-core" rev-parse HEAD)
[ "$got" = "$XRAY_SHA" ] || die "tag $XRAY_TAG points to $got, expected $XRAY_SHA"
fetch libXray "$libxray_repo" "$LIBXRAY_SHA"

while read -r p; do
  case "$p" in
    ''|'#'*) continue ;;
    xray-core/*) dir=Xray-core ;;
    libxray/*) dir=libXray ;;
    *) die "unknown patch location: $p" ;;
  esac
  [ -f "$patches/$p" ] || die "patch not found: $p"
  git -C "$work/$dir" apply --check "$patches/$p" || die "patch does not apply: $p"
  git -C "$work/$dir" apply "$patches/$p"
  echo "applied $p"
done < "$patches/series"
echo "ready: Xray-core $XRAY_TAG, libXray ${LIBXRAY_SHA:0:7}"
