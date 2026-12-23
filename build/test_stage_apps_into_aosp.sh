#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# Reject a directory that is not an initialized AOSP checkout.
mkdir -p "$TMP/not-aosp"
if bash "$SCRIPT_DIR/stage_apps_into_aosp.sh" --aosp-root "$TMP/not-aosp" >/dev/null 2>&1; then
  echo "Staging unexpectedly accepted a directory without build/envsetup.sh" >&2
  exit 1
fi

# An initialized but emulator-only AOSP tree must be rejected.
mkdir -p "$TMP/aosp-no-pc/build"
: > "$TMP/aosp-no-pc/build/envsetup.sh"
if bash "$SCRIPT_DIR/stage_apps_into_aosp.sh" --aosp-root "$TMP/aosp-no-pc" >/dev/null 2>&1; then
  echo "Staging unexpectedly accepted an emulator-only AOSP tree." >&2
  exit 1
fi

mkdir -p "$TMP/aosp/build" "$TMP/aosp/device/generic/x86_64_tablet" "$TMP/aosp/kernel/x86/zenith"
: > "$TMP/aosp/build/envsetup.sh"
cat > "$TMP/aosp/device/generic/x86_64_tablet/bliss_x86_64_tablet.mk" <<'PRODUCT'
PRODUCT_NAME := bliss_x86_64_tablet
PRODUCT_DEVICE := x86_64_tablet
BOARD_IS_ZENITH_BUILD := true
PRODUCT
cat > "$TMP/aosp/device/generic/x86_64_tablet/BoardConfig.mk" <<'BOARD'
TARGET_ARCH := x86_64
TARGET_CPU_ABI := x86_64
TARGET_KERNEL_SOURCE := $(KERNEL_DIR)
BOARD_USES_ALSA_AUDIO := true
BOARD_MESA3D_GALLIUM_DRIVERS := crocus iris i915 nouveau r600 radeonsi
BOARD_WPA_SUPPLICANT_DRIVER := NL80211
BOARD
: > "$TMP/aosp/device/generic/x86_64_tablet/device.mk"
printf '%s\n' 'VERSION = 6.18.21' > "$TMP/aosp/kernel/x86/zenith/Makefile"
printf '%s\n' 'upstream sentinel: must remain unchanged' > "$TMP/aosp/device/UPSTREAM_SENTINEL"

# Run twice and ensure removed source files do not linger in owned destinations.
bash "$SCRIPT_DIR/stage_apps_into_aosp.sh" --aosp-root "$TMP/aosp"
bash "$SCRIPT_DIR/stage_apps_into_aosp.sh" --aosp-root "$TMP/aosp"
printf "%s\\n" "stale" > "$TMP/aosp/device/iceos/x86_64/STALE_DEVICE_FILE"
printf "%s\\n" "stale" > "$TMP/aosp/vendor/iceos/platform/launcher3/STALE_LAUNCHER_FILE"
bash "$SCRIPT_DIR/stage_apps_into_aosp.sh" --aosp-root "$TMP/aosp"
test ! -e "$TMP/aosp/device/iceos/x86_64/STALE_DEVICE_FILE"
test ! -e "$TMP/aosp/vendor/iceos/platform/launcher3/STALE_LAUNCHER_FILE"

# Refuse to merge into an existing vendor/iceos tree that this helper does not own.
cp -a "$TMP/aosp" "$TMP/aosp-unmanaged"
rm "$TMP/aosp-unmanaged/vendor/iceos/.iceos-managed-staging"
printf '%s\n' 'user-owned content' > "$TMP/aosp-unmanaged/vendor/iceos/KEEP_ME"
if bash "$SCRIPT_DIR/stage_apps_into_aosp.sh" --aosp-root "$TMP/aosp-unmanaged" >/dev/null 2>&1; then
  echo "Staging unexpectedly accepted an unmanaged vendor/iceos destination." >&2
  exit 1
fi
grep -q 'user-owned content' "$TMP/aosp-unmanaged/vendor/iceos/KEEP_ME"

# A symlinked spelling of the AOSP root is canonicalized before writes.
ln -s "$TMP/aosp" "$TMP/aosp-root-alias"
bash "$SCRIPT_DIR/stage_apps_into_aosp.sh" --aosp-root "$TMP/aosp-root-alias" >/dev/null

# Nested links in an otherwise marker-owned destination are rejected before
# cleanup or copying can touch their external targets.
cp -a "$TMP/aosp" "$TMP/aosp-nested-symlink"
mkdir -p "$TMP/aosp-nested-symlink/external"
printf '%s\\n' 'nested destination sentinel' > "$TMP/aosp-nested-symlink/external/KEEP_ME"
ln -s "$TMP/aosp-nested-symlink/external/KEEP_ME" "$TMP/aosp-nested-symlink/vendor/iceos/apps/IceHome/EXTERNAL_LINK"
if bash "$SCRIPT_DIR/stage_apps_into_aosp.sh" --aosp-root "$TMP/aosp-nested-symlink" >/dev/null 2>&1; then
  echo "Staging unexpectedly accepted a nested symlink in a managed destination." >&2
  exit 1
fi
grep -q 'nested destination sentinel' "$TMP/aosp-nested-symlink/external/KEEP_ME"

# Ownership markers must be regular files, never symlinks to external paths.
cp -a "$TMP/aosp" "$TMP/aosp-marker-symlink"
mkdir -p "$TMP/aosp-marker-symlink/external"
printf '%s\\n' 'external marker sentinel' > "$TMP/aosp-marker-symlink/external/KEEP_ME"
rm "$TMP/aosp-marker-symlink/vendor/iceos/.iceos-managed-staging"
ln -s "$TMP/aosp-marker-symlink/external/KEEP_ME" "$TMP/aosp-marker-symlink/vendor/iceos/.iceos-managed-staging"
if bash "$SCRIPT_DIR/stage_apps_into_aosp.sh" --aosp-root "$TMP/aosp-marker-symlink" >/dev/null 2>&1; then
  echo "Staging unexpectedly accepted a symlinked ownership marker." >&2
  exit 1
fi
grep -q 'external marker sentinel' "$TMP/aosp-marker-symlink/external/KEEP_ME"

# Refuse symlinked parent directories as well as symlinked final destinations.
cp -a "$TMP/aosp" "$TMP/aosp-device-parent-symlink"
mkdir -p "$TMP/aosp-device-parent-symlink/external-device"
rm -rf "$TMP/aosp-device-parent-symlink/device/iceos"
ln -s "$TMP/aosp-device-parent-symlink/external-device" "$TMP/aosp-device-parent-symlink/device/iceos"
if bash "$SCRIPT_DIR/stage_apps_into_aosp.sh" --aosp-root "$TMP/aosp-device-parent-symlink" >/dev/null 2>&1; then
  echo "Staging unexpectedly accepted a symlinked device parent." >&2
  exit 1
fi
test -z "$(find "$TMP/aosp-device-parent-symlink/external-device" -mindepth 1 -print -quit)"

# The device tree is outside vendor/iceos and must have its own ownership guard.
cp -a "$TMP/aosp" "$TMP/aosp-device-unmanaged"
rm -f "$TMP/aosp-device-unmanaged/device/iceos/x86_64/.iceos-managed-staging"
mkdir -p "$TMP/aosp-device-unmanaged/device/iceos/x86_64"
printf '%s\n' 'device-owned content' > "$TMP/aosp-device-unmanaged/device/iceos/x86_64/KEEP_ME"
if bash "$SCRIPT_DIR/stage_apps_into_aosp.sh" --aosp-root "$TMP/aosp-device-unmanaged" >/dev/null 2>&1; then
  echo "Staging unexpectedly accepted an unmanaged IceOS device destination." >&2
  exit 1
fi
grep -q 'device-owned content' "$TMP/aosp-device-unmanaged/device/iceos/x86_64/KEEP_ME"

test -f "$TMP/aosp/vendor/iceos/.iceos-managed-staging"
test -f "$TMP/aosp/device/iceos/x86_64/.iceos-managed-staging"
test -f "$TMP/aosp/vendor/iceos/apps/Android.bp"
test -f "$TMP/aosp/vendor/iceos/platform/launcher3/IceDockRepository.java"
for launcher_source in "$REPO_ROOT"/platform/launcher3/*.java; do
  test -f "$TMP/aosp/vendor/iceos/platform/launcher3/$(basename "$launcher_source")"
  cmp "$launcher_source" "$TMP/aosp/vendor/iceos/platform/launcher3/$(basename "$launcher_source")"
done
test ! -e "$TMP/aosp/vendor/iceos/platform/systemui/IceDockCoreStartable.java"

for app in IceHome IceExplorer IceSettings IceDock IceControlCenter IceNotes IcePDF IceWindow; do
  test -f "$TMP/aosp/vendor/iceos/apps/$app/Android.bp"
  cmp "$REPO_ROOT/apps/$app/Android.bp" "$TMP/aosp/vendor/iceos/apps/$app/Android.bp"
  cmp "$REPO_ROOT/apps/$app/AndroidManifest.xml" "$TMP/aosp/vendor/iceos/apps/$app/AndroidManifest.xml"
  if [[ "$app" == "IceDock" ]]; then
    test -f "$TMP/aosp/vendor/iceos/apps/IceDock/src/com/iceos/dock/DockStateProvider.java"
    cmp "$REPO_ROOT/apps/IceDock/src/com/iceos/dock/DockStateProvider.java" "$TMP/aosp/vendor/iceos/apps/IceDock/src/com/iceos/dock/DockStateProvider.java"
  fi
done

test -f "$TMP/aosp/device/iceos/x86_64/AndroidProducts.mk"
test -f "$TMP/aosp/device/iceos/x86_64/iceos_x86_64.mk"
test -f "$TMP/aosp/device/iceos/x86_64/android.software.freeform_window_management.xml"
test -f "$TMP/aosp/device/iceos/x86_64/overlay/frameworks/base/core/res/res/values/config.xml"
test -f "$TMP/aosp/device/iceos/x86_64/overlay/frameworks/base/packages/SystemUI/res/values/config.xml"
cmp "$REPO_ROOT/device/iceos/x86_64/device.mk" "$TMP/aosp/device/iceos/x86_64/device.mk"
cmp "$REPO_ROOT/device/iceos/x86_64/iceos_x86_64.mk" "$TMP/aosp/device/iceos/x86_64/iceos_x86_64.mk"
cmp "$REPO_ROOT/device/iceos/x86_64/overlay/frameworks/base/core/res/res/values/config.xml" "$TMP/aosp/device/iceos/x86_64/overlay/frameworks/base/core/res/res/values/config.xml"
cmp "$REPO_ROOT/device/iceos/x86_64/overlay/frameworks/base/packages/SystemUI/res/values/config.xml" "$TMP/aosp/device/iceos/x86_64/overlay/frameworks/base/packages/SystemUI/res/values/config.xml"
python3 -c 'import xml.etree.ElementTree as ET; ET.parse("'"$TMP"'/aosp/device/iceos/x86_64/android.software.freeform_window_management.xml"); ET.parse("'"$TMP"'/aosp/device/iceos/x86_64/overlay/frameworks/base/core/res/res/values/config.xml"); ET.parse("'"$TMP"'/aosp/device/iceos/x86_64/overlay/frameworks/base/packages/SystemUI/res/values/config.xml")'
grep -q "PRODUCT_PACKAGE_OVERLAYS" "$TMP/aosp/device/iceos/x86_64/device.mk"
grep -q "android.software.freeform_window_management.xml" "$TMP/aosp/device/iceos/x86_64/device.mk"
grep -q 'PRODUCT_PACKAGES' "$TMP/aosp/vendor/iceos/products/iceos_apps.mk"
for module in IceHome IceExplorer IceSettings IceDock IceControlCenter IceNotes IcePDF IceWindow; do
  grep -q "    $module" "$TMP/aosp/vendor/iceos/products/iceos_apps.mk"
done
grep -q 'PRODUCT_NAME := iceos_x86_64' "$TMP/aosp/device/iceos/x86_64/iceos_x86_64.mk"
grep -q 'device/generic/x86_64_tablet/bliss_x86_64_tablet.mk' "$TMP/aosp/device/iceos/x86_64/iceos_x86_64.mk"
grep -q 'upstream sentinel: must remain unchanged' "$TMP/aosp/device/UPSTREAM_SENTINEL"

echo "IceOS AOSP staging integration test passed."
