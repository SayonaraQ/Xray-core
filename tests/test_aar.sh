#!/usr/bin/env bash
# libXray.aar: native code for every ABI, 16 KB pages, the Java methods the app calls.
set -uo pipefail
root=$(cd "$(dirname "$0")/.." && pwd); aar=$(realpath "${1:?usage: test_aar.sh FILE.aar}")
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
fail=0
check() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: want '$2', got '$3'"; fail=1; fi; }
unzip -q "$aar" -d "$tmp" 2>/dev/null
for abi in arm64-v8a armeabi-v7a x86_64; do
  so="$tmp/jni/$abi/libgojni.so"
  check "$abi: library" yes "$([ -s "$so" ] && echo yes)"
done
for abi in arm64-v8a x86_64; do
  check "$abi: 16 KB pages" 0x4000 "$(readelf -lW "$tmp/jni/$abi/libgojni.so" 2>/dev/null | awk '$1=="LOAD"{print $NF}' | sort -u | paste -sd,)"
done
lib=$(javap -cp "$tmp/classes.jar" libXray.LibXray 2>&1); dc=$(javap -cp "$tmp/classes.jar" libXray.DialerController 2>&1)
has() { check "$1" 1 "$(grep -cF "$2" <<<"$3")"; }
has "invoke" "String invoke(java.lang.String)" "$lib"
has "registerDialerController" "void registerDialerController(libXray.DialerController)" "$lib"
has "setDNS" "void setDNS(libXray.DialerController, java.lang.String) throws java.lang.Exception" "$lib"
has "resetDNS" "void resetDNS()" "$lib"
has "protectFd" "boolean protectFd(long)" "$dc"
has "setIdle" "void setIdle(boolean)" "$lib"
has "checkNow" "void checkNow()" "$lib"
has "pingEach" "void pingEach(java.lang.String, libXray.PingListener) throws java.lang.Exception" "$lib"
has "onPing" "void onPing(long, long)" "$(javap -cp "$tmp/classes.jar" libXray.PingListener 2>&1)"
. "$root/versions.env"
check "core version inside" 1 "$(( $(strings -n 5 "$tmp/jni/arm64-v8a/libgojni.so" 2>/dev/null | grep -c "nc\.$NC_REV-${XRAY_SHA:0:7}") > 0 ))"
echo "     size: $(du -h "$aar" 2>/dev/null | cut -f1), arm64 library: $(du -h "$tmp/jni/arm64-v8a/libgojni.so" 2>/dev/null | cut -f1)"
[ $fail = 0 ] && echo "test_aar: PASS" || { echo "test_aar: FAIL"; exit 1; }
