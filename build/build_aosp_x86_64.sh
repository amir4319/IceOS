#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="${AOSP_WORKSPACE:-$HOME/iceos-aosp}"
JOBS="${BUILD_JOBS:-$(nproc)}"

if [[ ! -d "$ROOT/build/make" || ! -f "$ROOT/build/envsetup.sh" ]]; then
  echo "ERROR: AOSP source tree not found at $ROOT"
  echo "Run build/fetch_aosp.sh on a capable Linux build host first."
  exit 1
fi

cd "$ROOT"
source build/envsetup.sh
lunch aosp_x86_64-userdebug
m -j"$JOBS"

echo
echo "AOSP x86_64 build completed."
echo "Output: $ROOT/out/target/product/generic_x86_64"
echo "NOTICE: This is an AOSP x86_64 emulator-oriented image, NOT a ThinkPad T530 installer or bootable PC ISO."
