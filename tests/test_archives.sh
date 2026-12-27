#!/usr/bin/env bash
# Release archives must satisfy the check in the Remnawave node Dockerfile word for word.
set -uo pipefail
root=$(cd "$(dirname "$0")/.." && pwd); out=$(cd "${1:?usage: test_archives.sh OUTDIR}" && pwd)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
fail=0
check() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: want '$2', got '$3'"; fail=1; fi; }
. "$root/versions.env"
for a in Xray-linux-64:x86-64 Xray-linux-arm64-v8a:aarch64; do
  z=${a%%:*}; arch=${a##*:}; mkdir "$tmp/$z"; cp "$out/$z.zip" "$out/$z.zip.dgst" "$tmp/" 2>/dev/null
  check "$z: node Dockerfile checksum" ok "$(cd "$tmp" && echo "$(awk '/^SHA2-256=/ { print $2 }' "$z.zip.dgst")  $z.zip" | sha256sum -c --status - && echo ok)"
  unzip -q "$tmp/$z.zip" -d "$tmp/$z" 2>/dev/null
  for f in xray geoip.dat geosite.dat LICENSE README.md; do check "$z: has $f" yes "$([ -s "$tmp/$z/$f" ] && echo yes)"; done
  check "$z: architecture" 1 "$(file -b "$tmp/$z/xray" | grep -ci "$arch")"
  check "$z: static binary" 1 "$(file -b "$tmp/$z/xray" | grep -c 'statically linked')"
done
v=$("$tmp/Xray-linux-64/xray" version 2>&1 | head -1); echo "     $v"
check "version is upstream" 1 "$(grep -c "^Xray ${XRAY_TAG#v} " <<<"$v")"
check "build is ours" 1 "$(grep -c "nc\.$NC_REV-${XRAY_SHA:0:7}" <<<"$v")"
[ $fail = 0 ] && echo "test_archives: PASS" || { echo "test_archives: FAIL"; exit 1; }
