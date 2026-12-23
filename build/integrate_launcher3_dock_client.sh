#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
  cat <<'USAGE'
Usage:
  bash build/integrate_launcher3_dock_client.sh --aosp-root PATH

Stages the IceDock pin repository, resolver, workspace-item factory and
per-taskbar controller into Android 17 Launcher3 Quickstep. It adds the
signature-protected provider read permission and applies a guarded patch to
TaskbarModelCallbacks so IceDock pins can occupy free taskbar hotseat slots.
A full Launcher3/Soong build and runtime validation are still required.
USAGE
}

AOSP_ROOT=""
while (($#)); do
  case "$1" in
    --aosp-root)
      [[ $# -ge 2 ]] || { echo "Missing path after --aosp-root" >&2; exit 2; }
      AOSP_ROOT="$2"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ -n "$AOSP_ROOT" ]] || { echo "--aosp-root is required" >&2; exit 2; }
LAUNCHER="$AOSP_ROOT/packages/apps/Launcher3"
BP="$LAUNCHER/Android.bp"
MANIFEST="$LAUNCHER/quickstep/AndroidManifest.xml"
DEST_DIR="$LAUNCHER/quickstep/src/com/android/launcher3/iceos"
DEST="$DEST_DIR/IceDockRepository.java"
ORDER_DEST="$DEST_DIR/IceDockPinOrder.java"
RESOLVER_DEST="$DEST_DIR/IceDockActivityResolver.java"
MERGE_DEST="$DEST_DIR/IceDockPinMerge.java"
FACTORY_DEST="$DEST_DIR/IceDockWorkspaceItemFactory.java"
CONTROLLER_DEST="$DEST_DIR/IceDockTaskbarPinController.java"
MATCHER_DEST="$DEST_DIR/IceDockHotseatMatcher.java"
PERMISSION="com.iceos.permission.READ_DOCK_STATE"
SOURCE_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SOURCE="$SOURCE_ROOT/platform/launcher3/IceDockRepository.java"
ORDER_SOURCE="$SOURCE_ROOT/platform/launcher3/IceDockPinOrder.java"
RESOLVER_SOURCE="$SOURCE_ROOT/platform/launcher3/IceDockActivityResolver.java"
MERGE_SOURCE="$SOURCE_ROOT/platform/launcher3/IceDockPinMerge.java"
FACTORY_SOURCE="$SOURCE_ROOT/platform/launcher3/IceDockWorkspaceItemFactory.java"
TASKBAR_CALLBACKS="$LAUNCHER/quickstep/src/com/android/launcher3/taskbar/TaskbarModelCallbacks.java"
TASKBAR_PATCHER="$SOURCE_ROOT/build/patch_launcher3_taskbar_model_callbacks.py"
CONTROLLER_SOURCE="$SOURCE_ROOT/platform/launcher3/IceDockTaskbarPinController.java"
MATCHER_SOURCE="$SOURCE_ROOT/platform/launcher3/IceDockHotseatMatcher.java"

# Never write through symlinked AOSP parents, Launcher3 directories, or target files.
for path in "$AOSP_ROOT/packages" "$AOSP_ROOT/packages/apps" "$LAUNCHER" \
            "$LAUNCHER/quickstep" "$LAUNCHER/quickstep/src" \
            "$LAUNCHER/quickstep/src/com" \
            "$LAUNCHER/quickstep/src/com/android" \
            "$LAUNCHER/quickstep/src/com/android/launcher3" \
            "$LAUNCHER/quickstep/src/com/android/launcher3/iceos" \
            "$LAUNCHER/quickstep/src/com/android/launcher3/taskbar" \
            "$BP" "$MANIFEST" "$TASKBAR_CALLBACKS"; do
  if [[ -L "$path" ]]; then
    echo "Refusing symlinked Launcher3 integration path: $path" >&2
    exit 1
  fi
done

for file in "$BP" "$MANIFEST" "$SOURCE" "$ORDER_SOURCE" "$RESOLVER_SOURCE" "$MERGE_SOURCE" "$FACTORY_SOURCE" "$CONTROLLER_SOURCE" "$MATCHER_SOURCE" "$TASKBAR_CALLBACKS" "$TASKBAR_PATCHER"; do
  [[ -f "$file" ]] || { echo "Missing required Launcher3 integration input: $file" >&2; exit 1; }
done

grep -Fq '"quickstep/src/**/*.java"' "$BP" || {
  echo "Unsupported Launcher3 Quickstep Java source glob" >&2; exit 1;
}
grep -Fq 'name: "Launcher3QuickStepLib"' "$BP" || {
  echo "Launcher3QuickStepLib target not found" >&2; exit 1;
}
grep -Fq 'name: "Launcher3QuickStep"' "$BP" || {
  echo "Launcher3QuickStep app target not found" >&2; exit 1;
}
grep -Fq 'quickstep/AndroidManifest.xml' "$BP" || {
  echo "Quickstep manifest is not referenced by Android.bp" >&2; exit 1;
}

for pair in "$ORDER_SOURCE:$ORDER_DEST" "$RESOLVER_SOURCE:$RESOLVER_DEST" "$MERGE_SOURCE:$MERGE_DEST" "$FACTORY_SOURCE:$FACTORY_DEST" "$CONTROLLER_SOURCE:$CONTROLLER_DEST" "$MATCHER_SOURCE:$MATCHER_DEST" "$SOURCE:$DEST"; do
  src="${pair%%:*}"; dst="${pair#*:}"
  if [[ -f "$dst" ]] && ! cmp -s "$src" "$dst"; then
    echo "Refusing to overwrite a different Launcher3 IceDock source: $dst" >&2
    exit 1
  fi
done

python3 - "$MANIFEST" "$BP" "$PERMISSION" <<'PY'
import pathlib, re, sys, xml.etree.ElementTree as ET
manifest = pathlib.Path(sys.argv[1])
bp = pathlib.Path(sys.argv[2])
permission = sys.argv[3]
manifest_source = manifest.read_text(encoding="utf-8")
root = ET.fromstring(manifest_source)
android_name = "{http://schemas.android.com/apk/res/android}name"
has_permission = any(
    node.tag == "uses-permission" and node.attrib.get(android_name) == permission
    for node in root
)
updated_manifest = manifest_source
if not has_permission:
    marker = "<application"
    if marker not in manifest_source:
        raise SystemExit("Quickstep manifest has no application element")
    updated_manifest = manifest_source.replace(
        marker,
        f'    <uses-permission android:name="{permission}" />\n    <application',
        1)
    ET.fromstring(updated_manifest)

bp_source = bp.read_text(encoding="utf-8")
module_start = None
module_end = None
search_from = 0
while True:
    candidate = bp_source.find("android_app", search_from)
    if candidate < 0:
        break
    brace = bp_source.find("{", candidate)
    if brace < 0:
        break
    depth = 0
    close = None
    for index in range(brace, len(bp_source)):
        if bp_source[index] == "{":
            depth += 1
        elif bp_source[index] == "}":
            depth -= 1
            if depth == 0:
                close = index + 1
                break
    if close is None:
        raise SystemExit("Unbalanced android_app module in Android.bp")
    block = bp_source[candidate:close]
    if re.search(r'\bname\s*:\s*"Launcher3QuickStep"\s*,?', block):
        module_start, module_end = candidate, close
        break
    search_from = close
if module_start is None:
    raise SystemExit("Could not isolate Launcher3QuickStep android_app module")
module = bp_source[module_start:module_end]
certificates = re.findall(r'\bcertificate\s*:\s*"([^"]+)"', module)
if certificates and certificates != ["platform"]:
    raise SystemExit("Launcher3QuickStep has a conflicting certificate; refusing unsafe permission integration")
if not certificates:
    module = re.sub(
        r'(name:\s*"Launcher3QuickStep"\s*,?)',
        r'\1\n    certificate: "platform",',
        module, count=1)
    bp_source = bp_source[:module_start] + module + bp_source[module_end:]

if not has_permission:
    manifest.write_text(updated_manifest, encoding="utf-8")
if not certificates:
    bp.write_text(bp_source, encoding="utf-8")
PY
mkdir -p "$DEST_DIR"
for pair in "$CONTROLLER_SOURCE:$CONTROLLER_DEST" "$MATCHER_SOURCE:$MATCHER_DEST" "$SOURCE:$DEST" "$ORDER_SOURCE:$ORDER_DEST" "$RESOLVER_SOURCE:$RESOLVER_DEST" "$MERGE_SOURCE:$MERGE_DEST" "$FACTORY_SOURCE:$FACTORY_DEST"; do
  src="${pair%%:*}"; dst="${pair#*:}"
  [[ -f "$dst" ]] || cp "$src" "$dst"
done

python3 "$TASKBAR_PATCHER" "$TASKBAR_CALLBACKS"
echo "Staged IceDock provider client and patched TaskbarModelCallbacks to bind pins into free taskbar slots."
