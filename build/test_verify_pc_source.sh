#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
VERIFY="$SCRIPT_DIR/verify_pc_source.sh"

make_fixture() {
  local root="$1"
  mkdir -p "$root/build" "$root/device/generic/x86_64_tablet" "$root/kernel/x86/zenith"
  : > "$root/build/envsetup.sh"
  cat > "$root/device/generic/x86_64_tablet/BoardConfig.mk" <<'BOARD'
TARGET_ARCH := x86_64
TARGET_CPU_ABI := x86_64
TARGET_KERNEL_SOURCE := $(KERNEL_DIR)
BOARD_USES_ALSA_AUDIO := true
BOARD_MESA3D_GALLIUM_DRIVERS := crocus iris i915 nouveau r600 radeonsi
BOARD_WPA_SUPPLICANT_DRIVER := NL80211
BOARD
  cat > "$root/device/generic/x86_64_tablet/bliss_x86_64_tablet.mk" <<'PRODUCT'
PRODUCT_NAME := bliss_x86_64_tablet
PRODUCT_DEVICE := x86_64_tablet
BOARD_IS_ZENITH_BUILD := true
PRODUCT
  : > "$root/device/generic/x86_64_tablet/device.mk"
  printf '%s\n' 'VERSION = 6.18.21' > "$root/kernel/x86/zenith/Makefile"
}

# Reject non-source directories and emulator-only trees.
mkdir -p "$TMP/empty"
if bash "$VERIFY" --aosp-root "$TMP/empty" >/dev/null 2>&1; then
  echo "Verifier accepted a directory without build/envsetup.sh" >&2
  exit 1
fi
mkdir -p "$TMP/no-pc/build"
: > "$TMP/no-pc/build/envsetup.sh"
if bash "$VERIFY" --aosp-root "$TMP/no-pc" >/dev/null 2>&1; then
  echo "Verifier accepted an emulator-only tree" >&2
  exit 1
fi

make_fixture "$TMP/valid"
bash "$VERIFY" --aosp-root "$TMP/valid"

# Reject a product whose selected Zenith kernel project was not synchronized.
mv "$TMP/valid/kernel/x86/zenith/Makefile" "$TMP/valid/kernel/x86/zenith/Makefile.missing"
if bash "$VERIFY" --aosp-root "$TMP/valid" >/dev/null 2>&1; then
  echo "Verifier accepted a source tree without the selected PC kernel" >&2
  exit 1
fi
mv "$TMP/valid/kernel/x86/zenith/Makefile.missing" "$TMP/valid/kernel/x86/zenith/Makefile"

# Reject an x86 tree whose board configuration is not actually 64-bit x86.
sed -i 's/TARGET_ARCH := x86_64/TARGET_ARCH := arm64/' "$TMP/valid/device/generic/x86_64_tablet/BoardConfig.mk"
if bash "$VERIFY" --aosp-root "$TMP/valid" >/dev/null 2>&1; then
  echo "Verifier accepted a non-x86_64 board configuration" >&2
  exit 1
fi

# Reject missing graphics driver coverage rather than silently accepting a partial tree.
sed -i 's/TARGET_ARCH := arm64/TARGET_ARCH := x86_64/' "$TMP/valid/device/generic/x86_64_tablet/BoardConfig.mk"
sed -i 's/crocus iris i915 nouveau r600 radeonsi/crocus iris i915 nouveau/' "$TMP/valid/device/generic/x86_64_tablet/BoardConfig.mk"
if bash "$VERIFY" --aosp-root "$TMP/valid" >/dev/null 2>&1; then
  echo "Verifier accepted a PC board without AMD Mesa driver entries" >&2
  exit 1
fi

echo "IceOS generic PC source verifier tests passed."
