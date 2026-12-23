#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
AOSP="$TMP/aosp"
mkdir -p "$AOSP/build" \
  "$AOSP/packages/apps/Launcher3/quickstep/src/com/android/launcher3/taskbar" \
  "$AOSP/packages/apps/Launcher3/quickstep/src/com/android/quickstep" \
  "$AOSP/frameworks/base/packages/SystemUI/src" "$AOSP/frameworks/base/packages/SystemUI/res/values" \
  "$AOSP/frameworks/base/libs/WindowManager/Shell/src" \
  "$AOSP/frameworks/base/services/core/java/com/android/server/wm" \
  "$AOSP/frameworks/base/core/res/res/values" \
  "$AOSP/packages/apps/Launcher3/quickstep/dagger" \
  "$AOSP/packages/apps/Launcher3/src/com/android/launcher3/dagger"
: > "$AOSP/build/envsetup.sh"
TASKBAR_DIR="$AOSP/packages/apps/Launcher3/quickstep/src/com/android/launcher3/taskbar"
printf '%s\n' 'class TaskbarManagerImpl {}' > "$TASKBAR_DIR/TaskbarManagerImpl.java"
printf '%s\n' 'class TaskbarActivityContext {}' > "$TASKBAR_DIR/TaskbarActivityContext.java"
cat > "$TASKBAR_DIR/TaskbarModelCallbacks.java" <<'JAVA'
class TaskbarModelCallbacks {
  void commitItemsToUI() {}
  void updateHotseatItemInfos() {}
  void commitHotseatItemUpdates() {}
  void getTaskbarSpecsEvaluator() {}
  void getTaskbarUiThread() {}
}
JAVA
cat > "$TASKBAR_DIR/TaskbarView.java" <<'JAVA'
class TaskbarView {
  void updateItems() {}
  Object mHotseatIconsContainer;
  Object mRecentsAppIconContainer;
}
JAVA
printf '%s\n' 'class TaskbarViewController {}' > "$TASKBAR_DIR/TaskbarViewController.java"
printf '%s\n' 'class TaskbarPinningController {}' > "$TASKBAR_DIR/TaskbarPinningController.kt"
cat > "$TASKBAR_DIR/TaskbarModelCallbacksFactory.kt" <<'KOTLIN'
class TaskbarModelCallbacksFactory @Inject constructor() {
  fun create(): TaskbarModelCallbacks = TaskbarModelCallbacks()
}
KOTLIN
cat > "$AOSP/packages/apps/Launcher3/quickstep/dagger/QuickstepBindings.java" <<'JAVA'
@Module class QuickstepBindings {
  @Provides TaskbarModelCallbacksFactory provideFactory() { return new TaskbarModelCallbacksFactory(); }
}
JAVA
cat > "$AOSP/packages/apps/Launcher3/src/com/android/launcher3/dagger/LauncherAppComponent.java" <<'JAVA'
@Component interface LauncherAppComponent { TaskbarModelCallbacksFactory taskbarModelCallbacksFactory(); }
JAVA
printf '%s\n' 'class DisplayModel {}' > "$AOSP/packages/apps/Launcher3/quickstep/src/com/android/quickstep/DisplayModel.kt"
printf '%s\n' 'public class SystemUIService {}' > "$AOSP/frameworks/base/packages/SystemUI/src/SystemUIService.java"
printf '%s\n' 'class ShellInit {}' > "$AOSP/frameworks/base/libs/WindowManager/Shell/src/ShellInit.java"
printf '%s\n' 'class TaskOrganizerController {}' > "$AOSP/frameworks/base/services/core/java/com/android/server/wm/TaskOrganizerController.java"
printf '%s\n' '<bool name="config_isDesktopModeSupported">true</bool>' '<bool name="config_canInternalDisplayHostDesktops">true</bool>' '<bool name="config_showHomeBehindDesktop">true</bool>' '<integer name="config_maxDesktopWindowingActiveTasks">8</integer>' > "$AOSP/frameworks/base/core/res/res/values/config.xml"
printf '%s\n' '<bool name="config_enableDesktopFeatureSet">true</bool>' > "$AOSP/frameworks/base/packages/SystemUI/res/values/config.xml"

REPORT="$TMP/report.md"
bash "$ROOT/build/inspect_aosp_desktop.sh" --aosp-root "$AOSP" --output "$REPORT"
grep -q 'TaskbarManagerImpl.java' "$REPORT"
grep -q 'TaskbarActivityContext' "$REPORT"
grep -q 'TaskbarModelCallbacks' "$REPORT"
grep -q 'TaskbarView.java' "$REPORT"
grep -q 'TaskbarViewController' "$REPORT"
grep -q 'TaskbarPinningController' "$REPORT"
grep -q 'Launcher3 taskbar factory and Dagger wiring' "$REPORT"
grep -q 'TaskbarModelCallbacksFactory' "$REPORT"
grep -q 'QuickstepBindings.java' "$REPORT"
grep -q 'LauncherAppComponent.java' "$REPORT"
grep -q '@Provides' "$REPORT"
grep -q 'commitItemsToUI' "$REPORT"
grep -q 'updateHotseatItemInfos' "$REPORT"
grep -q 'commitHotseatItemUpdates' "$REPORT"
grep -q 'mHotseatIconsContainer' "$REPORT"
grep -q 'mRecentsAppIconContainer' "$REPORT"
grep -q 'TaskbarModelCallbacks: found commitItemsToUI' "$REPORT"
grep -q 'TaskbarModelCallbacks: found updateHotseatItemInfos' "$REPORT"
grep -q 'TaskbarModelCallbacks: found commitHotseatItemUpdates' "$REPORT"
grep -q 'TaskbarView: found mHotseatIconsContainer' "$REPORT"
grep -q 'TaskbarView: found mRecentsAppIconContainer' "$REPORT"
if grep -q 'MISSING' "$REPORT"; then
  echo "Inspector reported a missing taskbar seam in the complete fixture" >&2
  exit 1
fi
grep -q 'DisplayModel.kt' "$REPORT"
grep -q 'SystemUIService.java' "$REPORT"
grep -q 'ShellInit.java' "$REPORT"
grep -q 'TaskOrganizerController.java' "$REPORT"
grep -q 'config.xml' "$REPORT"
grep -q 'config_enableDesktopFeatureSet' "$REPORT"
grep -q 'config_canInternalDisplayHostDesktops' "$REPORT"
grep -q 'config_showHomeBehindDesktop' "$REPORT"
[[ -f "$AOSP/build/envsetup.sh" ]]
[[ ! -e "$AOSP/vendor" ]]

# Missing callback/view symbols must be reported, not silently treated as supported.
NEG="$TMP/negative-aosp"
NEG_TASKBAR="$NEG/packages/apps/Launcher3/quickstep/src/com/android/launcher3/taskbar"
mkdir -p "$NEG/build" "$NEG_TASKBAR"
: > "$NEG/build/envsetup.sh"
printf '%s\n' 'class TaskbarModelCallbacks { void commitItemsToUI() {} }' > "$NEG_TASKBAR/TaskbarModelCallbacks.java"
printf '%s\n' 'class TaskbarView { void updateItems() {} }' > "$NEG_TASKBAR/TaskbarView.java"
NEG_REPORT="$TMP/negative-report.md"
bash "$ROOT/build/inspect_aosp_desktop.sh" --aosp-root "$NEG" --output "$NEG_REPORT"
grep -q 'TaskbarModelCallbacks: found commitItemsToUI' "$NEG_REPORT"
grep -q 'TaskbarModelCallbacks: MISSING updateHotseatItemInfos' "$NEG_REPORT"
grep -q 'TaskbarView: MISSING mHotseatIconsContainer' "$NEG_REPORT"
echo "PASS AOSP desktop inspector positive and negative fixtures"
