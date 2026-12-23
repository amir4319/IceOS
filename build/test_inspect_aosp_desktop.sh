#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
AOSP="$TMP/aosp"
mkdir -p "$AOSP/build" "$AOSP/packages/SystemUI/src" "$AOSP/packages/SystemUI/res/values" \
  "$AOSP/libs/WindowManager/Shell/src" \
  "$AOSP/services/core/java/com/android/server/wm" \
  "$AOSP/frameworks/base/core/res/res/values"
: > "$AOSP/build/envsetup.sh"
printf '%s\n' 'public class SystemUIService {}' > "$AOSP/packages/SystemUI/src/SystemUIService.java"
printf '%s\n' 'class ShellInit {}' > "$AOSP/libs/WindowManager/Shell/src/ShellInit.java"
printf '%s\n' 'class TaskOrganizerController {}' > "$AOSP/services/core/java/com/android/server/wm/TaskOrganizerController.java"
printf '%s\n' '<bool name="config_isDesktopModeSupported">true</bool>' '<bool name="config_canInternalDisplayHostDesktops">true</bool>' '<bool name="config_showHomeBehindDesktop">true</bool>' '<integer name="config_maxDesktopWindowingActiveTasks">8</integer>' > "$AOSP/frameworks/base/core/res/res/values/config.xml"
printf '%s\n' '<bool name="config_enableDesktopFeatureSet">true</bool>' > "$AOSP/packages/SystemUI/res/values/config.xml"

REPORT="$TMP/report.md"
bash "$ROOT/build/inspect_aosp_desktop.sh" --aosp-root "$AOSP" --output "$REPORT"
grep -q 'SystemUIService.java' "$REPORT"
grep -q 'ShellInit.java' "$REPORT"
grep -q 'TaskOrganizerController.java' "$REPORT"
grep -q 'config.xml' "$REPORT"
grep -q 'config_enableDesktopFeatureSet' "$REPORT"
grep -q 'config_canInternalDisplayHostDesktops' "$REPORT"
grep -q 'config_showHomeBehindDesktop' "$REPORT"
[[ -f "$AOSP/build/envsetup.sh" ]]
[[ ! -e "$AOSP/vendor" ]]
echo "PASS AOSP desktop inspector fixture"
