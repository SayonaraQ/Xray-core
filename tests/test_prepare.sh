#!/usr/bin/env bash
# prepare.sh: pinned sources, patch order, refusal of a moved tag or a broken patch.
set -uo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
fail=0
check() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: want '$2', got '$3'"; fail=1; fi; }
. "$root/versions.env"

mkdir -p "$tmp/none"; : > "$tmp/none/series"
PATCH_DIR="$tmp/none" "$root/scripts/prepare.sh" "$tmp/clean" > "$tmp/clean.log" 2>&1
check "clean run exits 0" 0 $?
check "Xray-core is at the pinned commit" "$XRAY_SHA" "$(git -C "$tmp/clean/Xray-core" rev-parse HEAD 2>&1 | head -1)"
check "libXray is at the pinned commit" "$LIBXRAY_SHA" "$(git -C "$tmp/clean/libXray" rev-parse HEAD 2>&1 | head -1)"

# The remaining cases fetch from the first checkout instead of the network.
for r in Xray-core libXray; do git -C "$tmp/clean/$r" config uploadpack.allowAnySHA1InWant true; done
export XRAY_REPO="file://$tmp/clean/Xray-core" LIBXRAY_REPO="file://$tmp/clean/libXray"

mkdir -p "$tmp/good/xray-core" "$tmp/good/libxray"
new_file() { printf -- '--- /dev/null\n+++ b/%s\n@@ -0,0 +1 @@\n+%s\n' "$1" "$2"; }
new_file nc_probe.txt one > "$tmp/good/xray-core/0001-probe.patch"
printf -- '--- a/nc_probe.txt\n+++ b/nc_probe.txt\n@@ -1 +1 @@\n-one\n+two\n' > "$tmp/good/xray-core/0002-probe.patch"
new_file nc_wrapper.txt wrapper > "$tmp/good/libxray/0001-wrapper.patch"
printf '# comment\n\nxray-core/0001-probe.patch\nxray-core/0002-probe.patch\nlibxray/0001-wrapper.patch\n' > "$tmp/good/series"
PATCH_DIR="$tmp/good" "$root/scripts/prepare.sh" "$tmp/patched" > "$tmp/patched.log" 2>&1
check "patched run exits 0" 0 $?
check "patches apply in series order" two "$(cat "$tmp/patched/Xray-core/nc_probe.txt" 2>&1)"
check "libXray patch goes to libXray" wrapper "$(cat "$tmp/patched/libXray/nc_wrapper.txt" 2>&1)"

mkdir -p "$tmp/bad/xray-core"
printf -- '--- a/README.md\n+++ b/README.md\n@@ -1 +1 @@\n-no such line in upstream\n+x\n' > "$tmp/bad/xray-core/0001-broken.patch"
echo xray-core/0001-broken.patch > "$tmp/bad/series"
PATCH_DIR="$tmp/bad" "$root/scripts/prepare.sh" "$tmp/broken" > "$tmp/broken.log" 2>&1
check "broken patch is refused" 1 $?
check "broken patch is named" 1 "$(grep -c '^prepare: .*0001-broken.patch' "$tmp/broken.log")"

sed "s/^XRAY_SHA=.*/XRAY_SHA=$(printf '0%.0s' {1..40})/" "$root/versions.env" > "$tmp/moved.env"
VERSIONS_FILE="$tmp/moved.env" PATCH_DIR="$tmp/none" "$root/scripts/prepare.sh" "$tmp/moved" > "$tmp/moved.log" 2>&1
check "moved tag is refused" 1 $?
check "moved tag is explained" 1 "$(grep -c "^prepare: tag $XRAY_TAG points to $XRAY_SHA" "$tmp/moved.log")"

mkdir "$tmp/busy"; touch "$tmp/busy/keep"
PATCH_DIR="$tmp/none" "$root/scripts/prepare.sh" "$tmp/busy" > "$tmp/busy.log" 2>&1
check "non-empty workdir is refused" 1 $?
check "its files are untouched" keep "$(ls "$tmp/busy")"

[ $fail = 0 ] && echo "test_prepare: PASS" || { echo "test_prepare: FAIL"; exit 1; }
