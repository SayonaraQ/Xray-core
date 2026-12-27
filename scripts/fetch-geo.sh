#!/usr/bin/env bash
# Put geoip.dat and geosite.dat of the pinned Xray release into DIR.
# Usage: fetch-geo.sh DIR
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd); mkdir -p "${1:?usage: fetch-geo.sh DIR}"; dir=$(cd "$1" && pwd)
. "$root/versions.env"
cache=${NC_CACHE:-$HOME/.cache/nullcore-xray}; mkdir -p "$cache/geo"
zip="$cache/geo/$XRAY_LINUX64_SHA256.zip"
if ! echo "$XRAY_LINUX64_SHA256  $zip" | sha256sum -c --status - 2>/dev/null; then
  curl -fsSL --retry 3 -o "$zip.part" "https://github.com/XTLS/Xray-core/releases/download/$XRAY_TAG/Xray-linux-64.zip"
  echo "$XRAY_LINUX64_SHA256  $zip.part" | sha256sum -c --quiet -
  mv "$zip.part" "$zip"
fi
unzip -qo "$zip" geoip.dat geosite.dat -d "$dir"
