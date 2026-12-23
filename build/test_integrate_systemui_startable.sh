#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
SYS="$TMP/aosp/frameworks/base/packages/SystemUI"
mkdir -p "$SYS/src/com/android/systemui/dagger"
cat > "$SYS/Android.bp" <<'BP'
android_library { name: "SystemUI-core", srcs: ["src/**/*.java"] }
BP
cat > "$SYS/AndroidManifest.xml" <<'XML'
<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="com.android.systemui">
  <application />
</manifest>
XML
cat > "$SYS/src/com/android/systemui/dagger/ReferenceSystemUIModule.java" <<'JAVA'
package com.android.systemui.dagger;
import com.android.systemui.CoreStartable;
@Module(includes = {
    SystemUICoreStartableModule.class,
})
public abstract class ReferenceSystemUIModule {}
JAVA
bash "$SCRIPT_DIR/integrate_systemui_startable.sh" --aosp-root "$TMP/aosp"
DEST="$SYS/src/com/android/systemui/iceos"
for f in IceDockRepository.java IceDockTaskbarView.java IceDockCoreStartable.java IceDockStartableModule.java; do
  cmp "$ROOT/platform/systemui/$f" "$DEST/$f"
done
grep -q 'IceDockStartableModule.class' "$SYS/src/com/android/systemui/dagger/ReferenceSystemUIModule.java"
grep -q 'com.iceos.permission.READ_DOCK_STATE' "$SYS/AndroidManifest.xml"
grep -q 'setPinnedPackages(packageNames)' "$ROOT/platform/systemui/IceDockCoreStartable.java"
grep -q 'getTaskbarView()' "$ROOT/platform/systemui/IceDockCoreStartable.java"
grep -q 'extends HorizontalScrollView' "$ROOT/platform/systemui/IceDockTaskbarView.java"
grep -q 'setHorizontalScrollBarEnabled(false)' "$ROOT/platform/systemui/IceDockTaskbarView.java"
grep -q 'dockContents.addView' "$ROOT/platform/systemui/IceDockTaskbarView.java"
grep -q 'setOnClickListener' "$ROOT/platform/systemui/IceDockTaskbarView.java"
grep -q 'getLaunchIntentForPackage' "$ROOT/platform/systemui/IceDockTaskbarView.java"
grep -q 'ActivityNotFoundException | SecurityException' "$ROOT/platform/systemui/IceDockTaskbarView.java"
grep -q 'برنامه در دسترس نیست' "$ROOT/platform/systemui/IceDockTaskbarView.java"
grep -q 'اجرای برنامه ممکن نشد' "$ROOT/platform/systemui/IceDockTaskbarView.java"
grep -q 'setContentDescription(packageLabel(packageName))' "$ROOT/platform/systemui/IceDockTaskbarView.java"
grep -q 'implements CoreStartable' "$ROOT/platform/systemui/IceDockCoreStartable.java"
grep -q '@SysUISingleton' "$ROOT/platform/systemui/IceDockCoreStartable.java"
grep -q 'repository.start()' "$ROOT/platform/systemui/IceDockCoreStartable.java"
grep -q '@ClassKey(IceDockCoreStartable.class)' "$ROOT/platform/systemui/IceDockStartableModule.java"
grep -q 'throw new IllegalStateException("IceDock provider returned a null cursor")' "$ROOT/platform/systemui/IceDockRepository.java"
# Idempotent run must not duplicate module or permission declarations.
bash "$SCRIPT_DIR/integrate_systemui_startable.sh" --aosp-root "$TMP/aosp"
test "$(grep -c 'IceDockStartableModule.class' "$SYS/src/com/android/systemui/dagger/ReferenceSystemUIModule.java")" -eq 1
test "$(grep -c 'com.iceos.permission.READ_DOCK_STATE' "$SYS/AndroidManifest.xml")" -eq 1
echo "IceOS SystemUI CoreStartable integration test passed."
