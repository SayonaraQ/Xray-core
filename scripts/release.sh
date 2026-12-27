#!/usr/bin/env bash
# Build, test and publish the release for the current commit.
# Usage: release.sh [--publish]   Without --publish everything stays in out/.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd); cd "$root"
. ./versions.env
tag="$XRAY_TAG-nc.$NC_REV"
[ -z "$(git status --porcelain)" ] || { echo "release: commit your changes first" >&2; exit 1; }
rm -rf work out
bash scripts/prepare.sh work
bash scripts/test-core.sh work
bash scripts/build-linux.sh work out
bash tests/test_archives.sh out
bash scripts/build-aar.sh work out
bash tests/test_aar.sh out/libXray.aar
( cd out && sha256sum -- * > SHA256SUMS && cat SHA256SUMS )
[ "${1:-}" = --publish ] || { echo "release: $tag is ready in out/, not published"; exit 0; }
git fetch -q origin main && [ "$(git rev-parse HEAD)" = "$(git rev-parse FETCH_HEAD)" ] ||
  { echo "release: push this commit to main first" >&2; exit 1; }
gh release create "$tag" out/* --target "$(git rev-parse HEAD)" --title "$tag" \
  --notes "Built from the pinned upstream sources and patches/ at this tag. Checksums: SHA256SUMS and .dgst."
