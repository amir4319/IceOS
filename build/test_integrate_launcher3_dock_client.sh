#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

LAUNCHER="$TMP/aosp/packages/apps/Launcher3"
mkdir -p "$LAUNCHER/quickstep"
cat > "$LAUNCHER/Android.bp" <<'BP'
filegroup {
    name: "launcher-quickstep-src",
    srcs: [
        "quickstep/src/**/*.kt",
        "quickstep/src/**/*.java",
    ],
}
android_library {
    name: "Launcher3QuickStepLib",
    srcs: [":launcher-quickstep-src"],
}
android_app {
    name: "Launcher3QuickStep",
    manifest: "quickstep/AndroidManifest.xml",
}
BP
cat > "$LAUNCHER/quickstep/AndroidManifest.xml" <<'XML'
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    package="com.android.launcher3">
    <application android:label="Launcher3" />
</manifest>
XML

mkdir -p "$LAUNCHER/quickstep/src/com/android/launcher3/taskbar"
cat > "$LAUNCHER/quickstep/src/com/android/launcher3/taskbar/TaskbarModelCallbacks.java" <<'JAVA'
package com.android.launcher3.taskbar;
import java.util.Collections;
import java.util.List;
import com.android.launcher3.model.data.ItemInfo;
import com.android.launcher3.model.data.WorkspaceData;
import com.android.launcher3.LauncherSettings.Favorites;
class TaskbarModelCallbacks {
    private List<ItemInfo> mPredictedItems = Collections.emptyList();
    private final TestItems mHotseatItems = new TestItems();
    private final TaskbarActivityContext mContext = null;
    protected TaskbarControllers mControllers;
    public void init(TaskbarControllers controllers) {
        mControllers = controllers;
    }
    void commitItemsToUI() {}
    private static final class TestItems {
        int size() { return 0; }
        ItemInfo valueAt(int index) { return null; }
    }
    void slots() {
        int predictionSize = mPredictedItems.size();
        int predictionNextIndex = 0;
        ItemInfo[] hotseatItemInfos = new ItemInfo[1];
        for (int i = 0; i < hotseatItemInfos.length; i++) {
            if (hotseatItemInfos[i] == null && predictionNextIndex < predictionSize) {
                hotseatItemInfos[i] = mPredictedItems.get(predictionNextIndex);
                hotseatItemInfos[i].screenId = i;
                predictionNextIndex++;
            }
        }
    }
}
JAVA
bash "$SCRIPT_DIR/integrate_launcher3_dock_client.sh" --aosp-root "$TMP/aosp"
DEST="$LAUNCHER/quickstep/src/com/android/launcher3/iceos/IceDockRepository.java"
test -f "$DEST"
cmp "$ROOT/platform/launcher3/IceDockRepository.java" "$DEST"
grep -A8 'name: "Launcher3QuickStep"' "$LAUNCHER/Android.bp" | grep -q 'certificate: "platform"'
ORDER_DEST="$LAUNCHER/quickstep/src/com/android/launcher3/iceos/IceDockPinOrder.java"
test -f "$ORDER_DEST"
cmp "$ROOT/platform/launcher3/IceDockPinOrder.java" "$ORDER_DEST"
RESOLVER_DEST="$LAUNCHER/quickstep/src/com/android/launcher3/iceos/IceDockActivityResolver.java"
test -f "$RESOLVER_DEST"
cmp "$ROOT/platform/launcher3/IceDockActivityResolver.java" "$RESOLVER_DEST"
MERGE_DEST="$LAUNCHER/quickstep/src/com/android/launcher3/iceos/IceDockPinMerge.java"
test -f "$MERGE_DEST"
cmp "$ROOT/platform/launcher3/IceDockPinMerge.java" "$MERGE_DEST"
FACTORY_DEST="$LAUNCHER/quickstep/src/com/android/launcher3/iceos/IceDockWorkspaceItemFactory.java"
test -f "$FACTORY_DEST"
cmp "$ROOT/platform/launcher3/IceDockWorkspaceItemFactory.java" "$FACTORY_DEST"
grep -q "getTitleAndIcon" "$FACTORY_DEST"
grep -q "CacheLookupFlag.DEFAULT_LOOKUP_FLAG" "$FACTORY_DEST"
CONTROLLER_DEST="$LAUNCHER/quickstep/src/com/android/launcher3/iceos/IceDockTaskbarPinController.java"
test -f "$CONTROLLER_DEST"
cmp "$ROOT/platform/launcher3/IceDockTaskbarPinController.java" "$CONTROLLER_DEST"
grep -q "Executors.MODEL_EXECUTOR.execute" "$CONTROLLER_DEST"
grep -q "AtomicInteger generation" "$CONTROLLER_DEST"
grep -q "requestGeneration == generation.get()" "$CONTROLLER_DEST"
TASKBAR_CALLBACKS="$LAUNCHER/quickstep/src/com/android/launcher3/taskbar/TaskbarModelCallbacks.java"
grep -q 'mIceDockController.start();' "$TASKBAR_CALLBACKS"
grep -q 'dockNextIndex' "$TASKBAR_CALLBACKS"
grep -q 'hotseatItemInfos\[i\]\.cellX = i' "$TASKBAR_CALLBACKS"
grep -q 'alreadyInHotseat' "$TASKBAR_CALLBACKS"
grep -q 'while (predictionNextIndex < predictionSize)' "$TASKBAR_CALLBACKS"
grep -q 'for (ItemInfo dockItem : mIceDockItems)' "$TASKBAR_CALLBACKS"
grep -q 'isDuplicateForSameUser(dockItem, predictedItem)' "$TASKBAR_CALLBACKS"
grep -q 'mHotseatItems.valueAt(existingIndex)' "$TASKBAR_CALLBACKS"
grep -q 'IceDockHotseatMatcher' "$TASKBAR_CALLBACKS"
grep -q 'isDuplicateForSameUser(dockItem, existingItem)' "$TASKBAR_CALLBACKS"
MATCHER_DEST="$LAUNCHER/quickstep/src/com/android/launcher3/iceos/IceDockHotseatMatcher.java"
test -f "$MATCHER_DEST"
cmp "$ROOT/platform/launcher3/IceDockHotseatMatcher.java" "$MATCHER_DEST"
grep -q 'closeOnDestroy(mIceDockController)' "$TASKBAR_CALLBACKS"
grep -q 'android.os.UserHandle.getUserHandleForUid(android.os.Process.myUid())' "$TASKBAR_CALLBACKS"
grep -q 'SafeCloseable' "$CONTROLLER_DEST"

# Reject symlinked Launcher3 destinations before reading or writing through them.
SYMLINK_AOSP="$TMP/symlink-aosp"
SYMLINK_LAUNCHER="$SYMLINK_AOSP/packages/apps/Launcher3"
OUTSIDE_QUICKSTEP="$TMP/outside-quickstep"
mkdir -p "$SYMLINK_LAUNCHER" "$OUTSIDE_QUICKSTEP"
cp "$LAUNCHER/Android.bp" "$SYMLINK_LAUNCHER/Android.bp"
printf "%s\\n" "outside sentinel" > "$OUTSIDE_QUICKSTEP/KEEP_ME"
ln -s "$OUTSIDE_QUICKSTEP" "$SYMLINK_LAUNCHER/quickstep"
if bash "$SCRIPT_DIR/integrate_launcher3_dock_client.sh" --aosp-root "$SYMLINK_AOSP" >/dev/null 2>&1; then
  echo "Integration unexpectedly accepted a symlinked Quickstep destination" >&2
  exit 1
fi
grep -q "outside sentinel" "$OUTSIDE_QUICKSTEP/KEEP_ME"
test "$(find "$OUTSIDE_QUICKSTEP" -mindepth 1 -maxdepth 1 | wc -l)" -eq 1

# The source patcher must be idempotent on an already-integrated Launcher3 file.
patched_before="$(sha256sum "$TASKBAR_CALLBACKS" | cut -d' ' -f1)"
python3 "$ROOT/build/patch_launcher3_taskbar_model_callbacks.py" "$TASKBAR_CALLBACKS" >/dev/null
patched_after="$(sha256sum "$TASKBAR_CALLBACKS" | cut -d' ' -f1)"
test "$patched_before" = "$patched_after"

# Unsupported source must be rejected without writing a partial patch.
UNSUPPORTED_CALLBACKS="$TMP/UnsupportedTaskbarModelCallbacks.java"
printf '%s\\n' 'class TaskbarModelCallbacks { void init() {} }' > "$UNSUPPORTED_CALLBACKS"
unsupported_before="$(sha256sum "$UNSUPPORTED_CALLBACKS" | cut -d' ' -f1)"
if python3 "$ROOT/build/patch_launcher3_taskbar_model_callbacks.py" "$UNSUPPORTED_CALLBACKS" >/dev/null 2>&1; then
  echo "TaskbarModelCallbacks patcher unexpectedly accepted unsupported source" >&2
  exit 1
fi
unsupported_after="$(sha256sum "$UNSUPPORTED_CALLBACKS" | cut -d' ' -f1)"
test "$unsupported_before" = "$unsupported_after"

# A partially patched file must be rejected atomically instead of being
# mistaken for a complete integration.
PARTIAL_CALLBACKS="$TMP/PartialTaskbarModelCallbacks.java"
printf '%s\\n' 'class TaskbarModelCallbacks { String marker = "mIceDockController"; }' > "$PARTIAL_CALLBACKS"
partial_before="$(sha256sum "$PARTIAL_CALLBACKS" | cut -d' ' -f1)"
if python3 "$ROOT/build/patch_launcher3_taskbar_model_callbacks.py" "$PARTIAL_CALLBACKS" >/dev/null 2>&1; then
  echo "TaskbarModelCallbacks patcher unexpectedly accepted partial integration" >&2
  exit 1
fi
partial_after="$(sha256sum "$PARTIAL_CALLBACKS" | cut -d' ' -f1)"
test "$partial_before" = "$partial_after"

python3 - "$LAUNCHER/quickstep/AndroidManifest.xml" <<'PY'
import sys, xml.etree.ElementTree as ET
root = ET.parse(sys.argv[1]).getroot()
name = "{http://schemas.android.com/apk/res/android}name"
matches = [node for node in root if node.tag == "uses-permission"
           and node.attrib.get(name) == "com.iceos.permission.READ_DOCK_STATE"]
assert len(matches) == 1, f"expected one permission declaration, got {len(matches)}"
assert root.text is None or not root.text.strip(), "unexpected text before manifest children"
for child in root:
    assert child.tail is None or not child.tail.strip(), "unexpected text between manifest children"
PY

# Re-running is idempotent.
before="$(sha256sum "$LAUNCHER/quickstep/AndroidManifest.xml" | cut -d' ' -f1)"
bash "$SCRIPT_DIR/integrate_launcher3_dock_client.sh" --aosp-root "$TMP/aosp"
after="$(sha256sum "$LAUNCHER/quickstep/AndroidManifest.xml" | cut -d' ' -f1)"
test "$before" = "$after"
bp_before="$(sha256sum "$LAUNCHER/Android.bp" | cut -d' ' -f1)"
bash "$SCRIPT_DIR/integrate_launcher3_dock_client.sh" --aosp-root "$TMP/aosp"
bp_after="$(sha256sum "$LAUNCHER/Android.bp" | cut -d' ' -f1)"
test "$bp_before" = "$bp_after"

# A conflicting certificate must be rejected before any manifest or source mutation.
CONFLICT="$TMP/conflict/packages/apps/Launcher3"
mkdir -p "$CONFLICT/quickstep"
sed 's/name: "Launcher3QuickStep"/name: "Launcher3QuickStep", certificate: "release"/' \
  "$LAUNCHER/Android.bp" > "$CONFLICT/Android.bp"
cp "$LAUNCHER/quickstep/AndroidManifest.xml" "$CONFLICT/quickstep/AndroidManifest.xml"
if bash "$SCRIPT_DIR/integrate_launcher3_dock_client.sh" --aosp-root "$TMP/conflict" >/dev/null 2>&1; then
  echo "Integration unexpectedly accepted a conflicting Launcher3 certificate" >&2
  exit 1
fi
cmp "$LAUNCHER/quickstep/AndroidManifest.xml" "$CONFLICT/quickstep/AndroidManifest.xml"
test ! -d "$CONFLICT/quickstep/src"

# Unsupported Quickstep source layouts must be rejected before mutation.
BAD="$TMP/unsupported/packages/apps/Launcher3"
mkdir -p "$BAD/quickstep"
printf '%s\n' 'android_app { name: "Launcher3QuickStep" }' > "$BAD/Android.bp"
cp "$LAUNCHER/quickstep/AndroidManifest.xml" "$BAD/quickstep/AndroidManifest.xml"
if bash "$SCRIPT_DIR/integrate_launcher3_dock_client.sh" --aosp-root "$TMP/unsupported" >/dev/null 2>&1; then
  echo "Integration unexpectedly accepted unsupported Launcher3 source layout" >&2
  exit 1
fi
cmp "$LAUNCHER/quickstep/AndroidManifest.xml" "$BAD/quickstep/AndroidManifest.xml"

# A malformed manifest must not leave a partially modified Soong certificate.
BROKEN="$TMP/malformed/packages/apps/Launcher3"
mkdir -p "$BROKEN/quickstep"
sed '/certificate: "platform"/d' "$LAUNCHER/Android.bp" > "$BROKEN/Android.bp"
printf '%s\\n' '<manifest' > "$BROKEN/quickstep/AndroidManifest.xml"
bp_before="$(sha256sum "$BROKEN/Android.bp" | cut -d' ' -f1)"
if bash "$SCRIPT_DIR/integrate_launcher3_dock_client.sh" --aosp-root "$TMP/malformed" >/dev/null 2>&1; then
  echo "Integration unexpectedly accepted a malformed Quickstep manifest" >&2
  exit 1
fi
bp_after="$(sha256sum "$BROKEN/Android.bp" | cut -d' ' -f1)"
test "$bp_before" = "$bp_after"
test ! -d "$BROKEN/quickstep/src"

echo "IceOS Launcher3 dock client integration test passed."
