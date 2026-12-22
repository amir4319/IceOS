#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="${AOSP_WORKSPACE:-$HOME/iceos-aosp}"
JOBS="${BUILD_JOBS:-$(nproc)}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PRODUCT_OUT="$ROOT/out/target/product/generic_x86_64"

if ! [[ "$JOBS" =~ ^[1-9][0-9]*$ ]]; then
  echo "ERROR: BUILD_JOBS must be a positive integer." >&2
  exit 2
fi

if [[ "$(uname -s)" != "Linux" ]]; then
  echo "ERROR: Linux is required to build AOSP." >&2
  exit 1
fi

if [[ ! -d "$ROOT/build/make" || ! -f "$ROOT/build/envsetup.sh" ]]; then
  echo "ERROR: AOSP source tree not found at $ROOT" >&2
  echo "Run build/fetch_aosp.sh --sync on a capable Linux build host first." >&2
  exit 1
fi

cd "$ROOT"
source build/envsetup.sh
lunch aosp_x86_64-userdebug
m -j"$JOBS"

echo
echo "AOSP x86_64 build command completed."
echo "Expected output: $PRODUCT_OUT"
echo "NOTICE: This is an AOSP x86_64 development/emulator target, NOT a ThinkPad T530 installer or bootable PC ISO."

if [[ -f "$SCRIPT_DIR/validate_aosp_output.sh" ]]; then
  bash "$SCRIPT_DIR/validate_aosp_output.sh" "$PRODUCT_OUT"
else
  echo "WARNING: Output validator not found beside this script; validate the product output separately."
fi
