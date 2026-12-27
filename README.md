# Xray-core, Null Core build

Release archives of [Xray-core](https://github.com/XTLS/Xray-core) and an Android library built with
[libXray](https://github.com/XTLS/libXray), from pinned upstream sources plus the patches in `patches/`.
With an empty `patches/series` the code is exactly upstream.

This is not an official Xray release. Report upstream bugs to upstream.

| File | Purpose |
|---|---|
| `versions.env` | upstream tag and commit hashes, toolchain versions |
| `patches/` | our changes and the rules for them |
| `scripts/prepare.sh DIR` | fetch the sources, verify the hashes, apply the patches |
| `scripts/build-linux.sh DIR OUT` | `Xray-linux-64.zip`, `Xray-linux-arm64-v8a.zip` and `.dgst` files, laid out as upstream |
| `scripts/build-aar.sh DIR OUT` | `libXray.aar` (needs the Android SDK with the NDK from `versions.env`) |
| `scripts/test-core.sh DIR` | upstream tests for the packages we rely on |
| `scripts/release.sh` | all of the above, then `--publish` uploads a release |
| `tests/` | checks for the scripts and for what they produce |

A release tag is the upstream tag plus our revision: `v26.12.22-nc.1`.

License: MPL-2.0, the same as Xray-core. libXray is MIT.
