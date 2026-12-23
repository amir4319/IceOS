#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
  cat <<'USAGE'
Usage:
  bash build/integrate_launcher3_dock_client.sh --aosp-root PATH

Stages the IceDock pin repository into Android 17 Launcher3 Quickstep and adds
its signature-protected provider read permission. It does not patch taskbar UI,
task lifecycle, or display/window behavior.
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

for file in "$BP" "$MANIFEST" "$SOURCE" "$ORDER_SOURCE" "$RESOLVER_SOURCE" "$MERGE_SOURCE" "$FACTORY_SOURCE" "$CONTROLLER_SOURCE" "$TASKBAR_CALLBACKS" "$TASKBAR_PATCHER"; do
  [[ -f "$file" ]] || { echo "Missing expected Android 17 Launcher3 file: $file" >&2; exit 1; }
done

# Android 17 Launcher3 Quickstep's Soong filegroup includes quickstep/src Java.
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

if [[ -f "$ORDER_DEST" ]] && ! cmp -s "$ORDER_SOURCE" "$ORDER_DEST"; then
  echo "Refusing to overwrite a different Launcher3 IceDock pin-order helper: $ORDER_DEST" >&2
  exit 1
fi
if [[ -f "$RESOLVER_DEST" ]] && ! cmp -s "$RESOLVER_SOURCE" "$RESOLVER_DEST"; then
  echo "Refusing to overwrite a different Launcher3 IceDock activity resolver: $RESOLVER_DEST" >&2
  exit 1
fi
if [[ -f "$MERGE_DEST" ]] && ! cmp -s "$MERGE_SOURCE" "$MERGE_DEST"; then
  echo "Refusing to overwrite a different Launcher3 IceDock pin-merge helper: $MERGE_DEST" >&2
  exit 1
fi
if [[ -f "$FACTORY_DEST" ]] && ! cmp -s "$FACTORY_SOURCE" "$FACTORY_DEST"; then
  echo "Refusing to overwrite a different Launcher3 IceDock workspace-item factory: $FACTORY_DEST" >&2
  exit 1
fi
if [[ -f "$CONTROLLER_DEST" ]] && ! cmp -s "$CONTROLLER_SOURCE" "$CONTROLLER_DEST"; then
  echo "Refusing to overwrite a different Launcher3 IceDock taskbar controller: $CONTROLLER_DEST" >&2
  exit 1
fi
if [[ -f "$DEST" ]] && ! cmp -s "$SOURCE" "$DEST"; then
  echo "Refusing to overwrite a different Launcher3 IceDock repository: $DEST" >&2
  exit 1
fi

python3 - "$MANIFEST" "$BP" "$PERMISSION" <<'PY'
import pathlib, re, sys, xml.etree.ElementTree as ET
manifest = pathlib.Path(sys.argv[1])
bp = pathlib.Path(sys.argv[2])
permission = sys.argv[3]

# Validate the complete manifest before changing either input file.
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
    line = f'    <uses-permission android:name="{permission}" />\n    <application'
    updated_manifest = manifest_source.replace(marker, line, 1)
    ET.fromstring(updated_manifest)

# Ensure Quickstep and IceDock share the platform signing certificate.
bp_source = bp.read_text(encoding="utf-8")
target = re.search(
    r'android_app\s*\{(?:(?!\n\}).)*?name:\s*"Launcher3QuickStep"\s*,',
    bp_source, re.S)
if not target:
    raise SystemExit("Could not isolate Launcher3QuickStep android_app module")
module_start = target.start()
depth = 0
module_end = None
for index in range(bp_source.find("{", module_start), len(bp_source)):
    if bp_source[index] == "{":
        depth += 1
    elif bp_source[index] == "}":
        depth -= 1
        if depth == 0:
            module_end = index + 1
            break
if module_end is None:
    raise SystemExit("Unbalanced Launcher3QuickStep module")
module = bp_source[module_start:module_end]
certificates = re.findall(r'\bcertificate\s*:\s*"([^"]+)"', module)
if certificates and certificates != ["platform"]:
    raise SystemExit(
        "Launcher3QuickStep has a conflicting certificate; refusing unsafe permission integration")
if not certificates:
    module = re.sub(
        r'(name:\s*"Launcher3QuickStep"\s*,)',
        r'\1\n    certificate: "platform",',
        module, count=1)
    bp_source = bp_source[:module_start] + module + bp_source[module_end:]

# Commit the two validated edits only after every check has passed.
if not has_permission:
    manifest.write_text(updated_manifest, encoding="utf-8")
if not certificates:
    bp.write_text(bp_source, encoding="utf-8")
PY
mkdir -p "$DEST_DIR"
if [[ ! -f "$CONTROLLER_DEST" ]]; then
  cp "$CONTROLLER_SOURCE" "$CONTROLLER_DEST"
fi
if [[ ! -f "$DEST" ]]; then
  cp "$SOURCE" "$DEST"
fi
if [[ ! -f "$ORDER_DEST" ]]; then
  cp "$ORDER_SOURCE" "$ORDER_DEST"
fi
if [[ ! -f "$RESOLVER_DEST" ]]; then
  cp "$RESOLVER_SOURCE" "$RESOLVER_DEST"
fi
if [[ ! -f "$MERGE_DEST" ]]; then
  cp "$MERGE_SOURCE" "$MERGE_DEST"
fi
if [[ ! -f "$FACTORY_DEST" ]]; then
  cp "$FACTORY_SOURCE" "$FACTORY_DEST"
fi

python3 "$TASKBAR_PATCHER" "$TASKBAR_CALLBACKS"

echo "Staged IceDock provider client and patched TaskbarModelCallbacks to bind pins into free taskbar slots."
