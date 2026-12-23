#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

PRODUCT_DIR="${1:-${AOSP_OUTPUT_DIR:-$HOME/iceos-aosp/out/target/product/x86_64_tablet}}"

usage() {
  echo "Usage: validate_aosp_output.sh [PRODUCT_OUTPUT_DIRECTORY]"
  echo "Default: ~/iceos-aosp/out/target/product/x86_64_tablet"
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
if [[ -L "$SYSTEM_IMAGE" || ! -f "$SYSTEM_IMAGE" || ! -s "$SYSTEM_IMAGE" ]]; then
  echo "ERROR: system.img must be a non-empty regular file, not a symlink: $SYSTEM_IMAGE" >&2
  exit 1
fi

if ! command -v file >/dev/null 2>&1; then
  echo "ERROR: the 'file' utility is required to identify system.img." >&2
  exit 1
fi
IMAGE_TYPE="$(file -b -- "$SYSTEM_IMAGE")"
case "$IMAGE_TYPE" in
  *"Android sparse image"*|*"ext2 filesystem data"*|*"ext3 filesystem data"*|*"ext4 filesystem data"*)
    echo "system.img type: $IMAGE_TYPE"
    if [[ "$IMAGE_TYPE" == *"Android sparse image"* ]]; then
      command -v python3 >/dev/null 2>&1 || { echo "ERROR: python3 is required to validate Android sparse images." >&2; exit 1; }
      python3 "$SCRIPT_DIR/validate_android_sparse_image.py" "$SYSTEM_IMAGE"
    elif [[ "${ICEOS_CHECK_EXT_FS:-0}" == "1" ]]; then
      if ! command -v e2fsck >/dev/null 2>&1; then
        echo "ERROR: ICEOS_CHECK_EXT_FS=1 requires e2fsck." >&2
        exit 1
      fi
      echo "Running read-only ext filesystem check (e2fsck -f -n)."
      if ! e2fsck -f -n "$SYSTEM_IMAGE"; then
        echo "ERROR: ext filesystem consistency check failed; image was not modified." >&2
        exit 1
      fi
    else
      echo "NOTE: ext filesystem consistency check skipped (set ICEOS_CHECK_EXT_FS=1 to enable e2fsck -f -n)."
    fi
    ;;
  *)
    echo "ERROR: system.img is not recognized as an Android sparse or ext filesystem image." >&2
    echo "Detected type: $IMAGE_TYPE" >&2
    exit 1
    ;;
esac

echo "IceOS generic PC product output validation passed."
echo "Product directory: $PRODUCT_DIR"
echo "system.img size: $(du -h "$SYSTEM_IMAGE" | awk '{print $1}')"
for artifact in kernel initrd.img boot.img ramdisk.img userdata.img vendor.img; do
  if [[ -s "$PRODUCT_DIR/$artifact" ]]; then
    echo "[FOUND] $artifact"
  else
    echo "[OPTIONAL/MISSING] $artifact"
  fi
done

echo "LIMITATION: This validates the IceOS generic PC product output structure only."
echo "It does NOT establish compatibility across PC models or certify a live installer image."
