#!/usr/bin/env bash
set -Eeuo pipefail

PRODUCT_DIR="${1:-${AOSP_OUTPUT_DIR:-$HOME/iceos-aosp/out/target/product/generic_x86_64}}"

usage() {
  echo "Usage: validate_aosp_output.sh [PRODUCT_OUTPUT_DIRECTORY]"
  echo "Default: ~/iceos-aosp/out/target/product/generic_x86_64"
}

if [[ "${1:-}" == "--help" || "${1:-}" == "-h" ]]; then
  usage
  exit 0
fi

if [[ ! -d "$PRODUCT_DIR" ]]; then
  echo "ERROR: AOSP product output directory not found: $PRODUCT_DIR" >&2
  echo "Build iceos_x86_64-userdebug before validating its output." >&2
  exit 1
fi

SYSTEM_IMAGE="$PRODUCT_DIR/system.img"
if [[ ! -s "$SYSTEM_IMAGE" ]]; then
  echo "ERROR: system.img is missing or empty in: $PRODUCT_DIR" >&2
  exit 1
fi

echo "AOSP product output validation passed."
echo "Product directory: $PRODUCT_DIR"
echo "system.img size: $(du -h "$SYSTEM_IMAGE" | awk '{print $1}')"
for artifact in ramdisk.img userdata.img vendor.img kernel-ranchu; do
  if [[ -s "$PRODUCT_DIR/$artifact" ]]; then
    echo "[FOUND] $artifact"
  else
    echo "[OPTIONAL/MISSING] $artifact"
  fi
done

echo "LIMITATION: This validates an IceOS generic x86_64 development build artifact only."
echo "It does NOT establish ThinkPad T530 hardware compatibility or create a PC installer ISO."
