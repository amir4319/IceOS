#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

mkdir -p "$TMP/aosp/build"
: > "$TMP/aosp/build/envsetup.sh"

bash "$SCRIPT_DIR/stage_apps_into_aosp.sh" --aosp-root "$TMP/aosp"

test -f "$TMP/aosp/vendor/iceos/apps/Android.bp"

for app in IceHome IceExplorer IceSettings IceDock IceControlCenter IceNotes IcePDF IceWindow; do
  test -f "$TMP/aosp/vendor/iceos/apps/$app/Android.bp"
done

test -f "$TMP/aosp/device/iceos/x86_64/AndroidProducts.mk"
test -f "$TMP/aosp/device/iceos/x86_64/iceos_x86_64.mk"
test -f "$TMP/aosp/device/iceos/x86_64/android.software.freeform_window_management.xml"
test -f "$TMP/aosp/device/iceos/x86_64/overlay/frameworks/base/core/res/res/values/config.xml"
test -f "$TMP/aosp/device/iceos/x86_64/overlay/frameworks/base/packages/SystemUI/res/values/config.xml"
python3 -c 'import xml.etree.ElementTree as ET; ET.parse("'"$TMP"'/aosp/device/iceos/x86_64/android.software.freeform_window_management.xml"); ET.parse("'"$TMP"'/aosp/device/iceos/x86_64/overlay/frameworks/base/core/res/res/values/config.xml")'
grep -q "PRODUCT_PACKAGE_OVERLAYS" "$TMP/aosp/device/iceos/x86_64/device.mk"
grep -q "android.software.freeform_window_management.xml" "$TMP/aosp/device/iceos/x86_64/device.mk"
grep -q 'PRODUCT_PACKAGES' "$TMP/aosp/vendor/iceos/products/iceos_apps.mk"
grep -q 'IcePDF' "$TMP/aosp/vendor/iceos/products/iceos_apps.mk"
grep -q 'IceWindow' "$TMP/aosp/vendor/iceos/products/iceos_apps.mk"
grep -q 'PRODUCT_NAME := iceos_x86_64' "$TMP/aosp/device/iceos/x86_64/iceos_x86_64.mk"

echo "IceOS AOSP staging integration test passed."
