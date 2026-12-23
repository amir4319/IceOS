#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
  cat <<'USAGE'
Usage:
  bash build/inspect_aosp_desktop.sh --aosp-root PATH [--output FILE]

Read-only inspection of the selected AOSP checkout. Reports Launcher3 taskbar,
SystemUI, Shell, task organizer, desktop mode, and freeform integration points.
It does not modify AOSP files or claim that a patch is implemented.
USAGE
}

AOSP_ROOT=""
OUTPUT=""
while (($#)); do
  case "$1" in
    --aosp-root)
      [[ $# -ge 2 ]] || { echo "Missing path after --aosp-root" >&2; exit 2; }
      AOSP_ROOT="$2"; shift 2 ;;
    --output)
      [[ $# -ge 2 ]] || { echo "Missing file after --output" >&2; exit 2; }
      OUTPUT="$2"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ -n "$AOSP_ROOT" ]] || { echo "ERROR: --aosp-root is required." >&2; exit 2; }
[[ -f "$AOSP_ROOT/build/envsetup.sh" ]] || {
  echo "ERROR: Not an initialized AOSP source tree: $AOSP_ROOT" >&2
  exit 1
}
command -v grep >/dev/null 2>&1 || { echo "ERROR: grep is required." >&2; exit 1; }

AOSP_ROOT="$(cd "$AOSP_ROOT" && pwd)"
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT

{
  echo "# IceOS AOSP desktop integration inspection"
  echo
  echo "- AOSP root: $AOSP_ROOT"
  if [[ -f "$AOSP_ROOT/.repo/manifest.xml" ]]; then
    echo "- Manifest: $AOSP_ROOT/.repo/manifest.xml"
    grep -m1 -E '<manifest[^>]*revision=' "$AOSP_ROOT/.repo/manifest.xml" || true
  else
    echo "- Manifest: not found at .repo/manifest.xml"
  fi
  echo
  echo "## Candidate integration points"
  echo
  declare -A SEARCHES=(
    ["Launcher3 taskbar"]="packages/apps/Launcher3/quickstep/src/com/android/launcher3/taskbar"
    ["Launcher3 display and desktop lifecycle"]="packages/apps/Launcher3/quickstep/src/com/android/launcher3/taskbar packages/apps/Launcher3/quickstep/src/com/android/quickstep"
    ["SystemUI service"]="frameworks/base/packages/SystemUI"
    ["Shell initialization"]="frameworks/base/libs/WindowManager/Shell"
    ["Task organizer"]="frameworks/base/services/core/java/com/android/server/wm"
    ["Desktop mode"]="frameworks/base/packages/SystemUI frameworks/base/libs/WindowManager/Shell frameworks/base/services/core/java"
    ["Freeform and desktop configuration"]="frameworks/base/core/res/res/values frameworks/base/packages/SystemUI/res/values"
  )
  for label in "${!SEARCHES[@]}"; do
    echo "### $label"
    found=0
    for rel in ${SEARCHES[$label]}; do
      dir="$AOSP_ROOT/$rel"
      [[ -d "$dir" ]] || continue
      case "$label" in
        "Launcher3 taskbar") pattern='TaskbarManagerImpl|TaskbarActivityContext|TaskbarModelCallbacks|TaskbarView|TaskbarViewController|TaskbarPinningController|PerDisplayTaskbarResource|TaskbarRecentAppsController|TaskbarDesktopModeController' ;;
        "Launcher3 display and desktop lifecycle") pattern='DisplayModel|onDisplayAddSystemDecorations|onDisplayRemoveSystemDecorations|DesktopVisibilityController|TaskbarDesktopModeController' ;;
        "SystemUI service") pattern='class SystemUIService|SystemUIService' ;;
        "Shell initialization") pattern='class ShellInit|interface ShellInit|WMShell' ;;
        "Task organizer") pattern='TaskOrganizerController|TaskOrganizer|registerTaskOrganizer' ;;
        "Desktop mode") pattern='DesktopModeController|DesktopMode|FreeformTaskListener|DesktopTasksController|DesktopState|config_enableDesktopFeatureSet' ;;
        *) pattern='config_isDesktopModeSupported|config_supportsMultiWindow|config_canInternalDisplayHostDesktops|config_enterDesktopByDefaultOnFreeformDisplay|config_showHomeBehindDesktop|config_maxDesktopWindowingActiveTasks|config_enableDesktopFeatureSet' ;;
      esac
      while IFS=: read -r file line text; do
        printf '%s:%s:%s\n' "${file#"$AOSP_ROOT/"}" "$line" "$text"
        found=1
      done < <(grep -R -n -E -m 12 "$pattern" "$dir" --include='*.java' --include='*.kt' --include='*.xml' 2>/dev/null | head -n 40 || true)
    done
    if (( ! found )); then echo "No matching source files found in expected directories."; fi
    echo
  done
  echo "## Launcher3 taskbar integration seam"
  echo
  CALLBACKS="$AOSP_ROOT/packages/apps/Launcher3/quickstep/src/com/android/launcher3/taskbar/TaskbarModelCallbacks.java"
  TASKBAR_VIEW="$AOSP_ROOT/packages/apps/Launcher3/quickstep/src/com/android/launcher3/taskbar/TaskbarView.java"
  if [[ -f "$CALLBACKS" ]]; then
    for symbol in "commitItemsToUI" "updateHotseatItemInfos" "commitHotseatItemUpdates" "getTaskbarSpecsEvaluator" "getTaskbarUiThread"; do
      if grep -Fq "$symbol" "$CALLBACKS"; then
        echo "- TaskbarModelCallbacks: found $symbol"
      else
        echo "- TaskbarModelCallbacks: MISSING $symbol (review this branch before patching)"
      fi
    done
  else
    echo "- TaskbarModelCallbacks.java: not found"
  fi
  if [[ -f "$TASKBAR_VIEW" ]]; then
    for symbol in "updateItems(" "mHotseatIconsContainer" "mRecentsAppIconContainer"; do
      if grep -Fq "$symbol" "$TASKBAR_VIEW"; then
        echo "- TaskbarView: found $symbol"
      else
        echo "- TaskbarView: MISSING $symbol (review this branch before patching)"
      fi
    done
  else
    echo "- TaskbarView.java: not found"
  fi
  echo
  echo "## Launcher3 taskbar factory and Dagger wiring"
  echo
  DEDICATED=(
    "$AOSP_ROOT/packages/apps/Launcher3/quickstep/src/com/android/launcher3/taskbar"
    "$AOSP_ROOT/packages/apps/Launcher3/quickstep/dagger"
    "$AOSP_ROOT/packages/apps/Launcher3/quickstep/src/com/android/quickstep/dagger"
    "$AOSP_ROOT/packages/apps/Launcher3/src/com/android/launcher3/dagger"
  )
  DEDICATED_FOUND=0
  for dir in "${DEDICATED[@]}"; do
    [[ -d "$dir" ]] || continue
    while IFS=: read -r file line text; do
      printf '%s:%s:%s\n' "${file#"$AOSP_ROOT/"}" "$line" "$text"
      DEDICATED_FOUND=1
    done < <(grep -R -n -E -m 8 'TaskbarModelCallbacksFactory|TaskbarModelCallbacks|LauncherAppComponent|QuickstepBaseAppComponent|@Provides|@Binds|@Component|@Module' "$dir" --include='*.java' --include='*.kt' 2>/dev/null | head -n 100 || true)
  done
  if (( ! DEDICATED_FOUND )); then
    echo "No matching taskbar factory or Dagger declarations found in expected directories."
  fi
  echo
  echo "## Interpretation"
  echo
  echo "This is a source-location inventory, not proof that any API is stable or suitable."
  echo "Review the exact branch implementation and its tests before writing platform patches."
  echo "No source files were changed by this inspection."
} > "$TMP"

if [[ -n "$OUTPUT" ]]; then
  mkdir -p "$(dirname "$OUTPUT")"
  cp "$TMP" "$OUTPUT"
  echo "Wrote inspection report: $OUTPUT"
else
  cat "$TMP"
fi
