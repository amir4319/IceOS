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
PERMISSION="com.iceos.permission.READ_DOCK_STATE"
SOURCE_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SOURCE="$SOURCE_ROOT/platform/launcher3/IceDockRepository.java"
ORDER_SOURCE="$SOURCE_ROOT/platform/launcher3/IceDockPinOrder.java"

for file in "$BP" "$MANIFEST" "$SOURCE" "$ORDER_SOURCE"; do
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
if [[ -f "$DEST" ]] && ! cmp -s "$SOURCE" "$DEST"; then
  echo "Refusing to overwrite a different Launcher3 IceDock repository: $DEST" >&2
  exit 1
fi

python3 - "$MANIFEST" "$PERMISSION" <<'PY'
import pathlib, sys, xml.etree.ElementTree as ET
path = pathlib.Path(sys.argv[1])
permission = sys.argv[2]
source = path.read_text(encoding="utf-8")
root = ET.fromstring(source)
android_name = "{http://schemas.android.com/apk/res/android}name"
if any(node.tag == "uses-permission" and node.attrib.get(android_name) == permission
       for node in root):
    raise SystemExit(0)
marker = "<application"
if marker not in source:
    raise SystemExit("Quickstep manifest has no application element")
line = f'    <uses-permission android:name="{permission}" />\n    <application'
updated = source.replace(marker, line, 1)
ET.fromstring(updated)
path.write_text(updated, encoding="utf-8")
PY
mkdir -p "$DEST_DIR"
if [[ ! -f "$DEST" ]]; then
  cp "$SOURCE" "$DEST"
fi
if [[ ! -f "$ORDER_DEST" ]]; then
  cp "$ORDER_SOURCE" "$ORDER_DEST"
fi

echo "Staged IceDockRepository and IceDockPinOrder into Launcher3 Quickstep."
echo "This is a provider client only; the existing taskbar UI has not been modified."
