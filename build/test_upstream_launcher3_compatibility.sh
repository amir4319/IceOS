#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# This is the exact Launcher3 branch selected by BlissOS xylobium-x86.
UPSTREAM_REPO="https://github.com/LineageOS/android_packages_apps_Launcher3.git"
UPSTREAM_COMMIT="e8af433fa8f0dcfeb01d304e827dd3f5d990d5d1"
CHECKOUT="$TMP/packages/apps/Launcher3"
git init -q "$CHECKOUT"
git -C "$CHECKOUT" remote add origin "$UPSTREAM_REPO"
git -C "$CHECKOUT" fetch --quiet --depth=1 origin "$UPSTREAM_COMMIT"
git -C "$CHECKOUT" checkout --quiet --detach FETCH_HEAD
git -C "$CHECKOUT" sparse-checkout init --no-cone
cat > "$CHECKOUT/.git/info/sparse-checkout" <<'SPARSE'
/Android.bp
/quickstep/AndroidManifest.xml
/quickstep/src/com/android/launcher3/taskbar/TaskbarModelCallbacks.java
SPARSE
git -C "$CHECKOUT" read-tree -mu HEAD

# Verify that the real upstream source still matches the patcher's guarded API anchors.
CALLBACKS="$CHECKOUT/quickstep/src/com/android/launcher3/taskbar/TaskbarModelCallbacks.java"
grep -Fq 'private List<ItemInfo> mPredictedItems = Collections.emptyList();' "$CALLBACKS"
grep -Fq 'public void init(TaskbarControllers controllers)' "$CALLBACKS"
grep -Fq 'mContext.getTaskbarSpecsEvaluator().getMaxPinnableCount()' "$CALLBACKS" || \
  grep -Fq 'getTaskbarSpecsEvaluator().getMaxPinnableCount()' "$CALLBACKS"
grep -Fq 'mContext.closeOnDestroy(' "$CALLBACKS"
grep -Fq 'mHotseatItems.valueAt(i)' "$CALLBACKS"

# Apply the real integration against the pinned upstream tree.
bash "$SCRIPT_DIR/integrate_launcher3_dock_client.sh" --aosp-root "$TMP"
grep -Fq 'mIceDockController.start();' "$CALLBACKS"
grep -Fq 'dockNextIndex' "$CALLBACKS"
grep -Fq 'IceDockHotseatMatcher' "$CALLBACKS"
grep -Fq 'while (predictionNextIndex < predictionSize)' "$CALLBACKS"
grep -Fq 'for (ItemInfo dockItem : mIceDockItems)' "$CALLBACKS"
grep -Fq 'isDuplicateForSameUser(dockItem, predictedItem)' "$CALLBACKS"
grep -Fq 'hotseatItemInfos[i].cellX = i;' "$CALLBACKS"
grep -Fq 'certificate: "platform"' "$CHECKOUT/Android.bp"
python3 - "$CHECKOUT/quickstep/AndroidManifest.xml" <<'PY'
import sys
import xml.etree.ElementTree as ET
root = ET.parse(sys.argv[1]).getroot()
name = "{http://schemas.android.com/apk/res/android}name"
assert sum(1 for node in root if node.tag == "uses-permission"
           and node.attrib.get(name) == "com.iceos.permission.READ_DOCK_STATE") == 1
PY

# Reapplication must remain idempotent on the actual upstream source.
before="$(sha256sum "$CALLBACKS" "$CHECKOUT/Android.bp" "$CHECKOUT/quickstep/AndroidManifest.xml")"
bash "$SCRIPT_DIR/integrate_launcher3_dock_client.sh" --aosp-root "$TMP"
after="$(sha256sum "$CALLBACKS" "$CHECKOUT/Android.bp" "$CHECKOUT/quickstep/AndroidManifest.xml")"
test "$before" = "$after"

echo "Pinned LineageOS 24.0 Launcher3 integration compatibility test passed."
