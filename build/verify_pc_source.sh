#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  bash build/verify_pc_source.sh --aosp-root PATH

Checks that a synced source checkout contains the BlissOS generic x86_64 PC
product and the expected CPU, kernel, audio, wireless, and Mesa configuration.
This is a source-tree consistency check, not a build or hardware certification.
USAGE
}

AOSP_ROOT=""
while (($#)); do
  case "$1" in
    --aosp-root)
      [[ $# -ge 2 ]] || { echo "Missing path after --aosp-root" >&2; exit 2; }
      AOSP_ROOT="$2"
      shift 2
      ;;
    --help|-h) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ -n "$AOSP_ROOT" ]] || { echo "--aosp-root is required" >&2; exit 2; }
PC_DEVICE="$AOSP_ROOT/device/generic/x86_64_tablet"
[[ -f "$AOSP_ROOT/build/envsetup.sh" ]] || {
  echo "Not an initialized Android source tree: $AOSP_ROOT" >&2
  exit 1
}
for file in BoardConfig.mk bliss_x86_64_tablet.mk device.mk; do
  [[ -f "$PC_DEVICE/$file" ]] || {
    echo "Missing generic PC source file: device/generic/x86_64_tablet/$file" >&2
    exit 1
  }
done

BOARD="$PC_DEVICE/BoardConfig.mk"
PRODUCT="$PC_DEVICE/bliss_x86_64_tablet.mk"
KERNEL="$AOSP_ROOT/kernel/x86/zenith"
require_match() {
  local file="$1" pattern="$2" description="$3"
  if ! grep -Eq "$pattern" "$file"; then
    echo "PC source validation failed: $description ($file)" >&2
    exit 1
  fi
}

require_match "$BOARD" '^TARGET_ARCH[[:space:]]*:?=[[:space:]]*x86_64' "64-bit x86 target"
require_match "$BOARD" '^TARGET_CPU_ABI[[:space:]]*:?=[[:space:]]*x86_64' "x86_64 primary ABI"
require_match "$BOARD" '^TARGET_KERNEL_SOURCE[[:space:]]*:?=[[:space:]]*\$\(KERNEL_DIR\)' "configurable PC kernel source"
require_match "$BOARD" '^BOARD_USES_ALSA_AUDIO[[:space:]]*:=[[:space:]]*true' "ALSA audio support"
require_match "$BOARD" '^BOARD_MESA3D_GALLIUM_DRIVERS[[:space:]]*:=' "Mesa Gallium driver configuration"
require_match "$BOARD" '(^|[[:space:]])(i915|iris|crocus)([[:space:]]|$)' "Intel Mesa driver"
require_match "$BOARD" '(^|[[:space:]])(radeonsi|r600)([[:space:]]|$)' "AMD Mesa driver"
require_match "$BOARD" '(^|[[:space:]])nouveau([[:space:]]|$)' "Nouveau Mesa driver"
require_match "$BOARD" '^BOARD_WPA_SUPPLICANT_DRIVER[[:space:]]*:=[[:space:]]*NL80211' "generic nl80211 Wi-Fi stack"
require_match "$PRODUCT" 'PRODUCT_NAME[[:space:]]*:=[[:space:]]*bliss_x86_64_tablet' "expected upstream PC product identity"
require_match "$PRODUCT" 'PRODUCT_DEVICE[[:space:]]*:=[[:space:]]*x86_64_tablet' "expected generic PC device identity"
require_match "$PRODUCT" 'BOARD_IS_ZENITH_BUILD[[:space:]]*:=[[:space:]]*true' "Zenith kernel selection"
[[ -s "$KERNEL/Makefile" ]] || {
  echo "PC source validation failed: selected Zenith kernel Makefile is missing ($KERNEL/Makefile)" >&2
  exit 1
}

echo "Generic x86_64 PC source validation passed."
echo "This confirms source configuration only; it does not prove a successful build or hardware compatibility."
