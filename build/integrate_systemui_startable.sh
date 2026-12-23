#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  bash build/integrate_systemui_startable.sh --aosp-root PATH

Stages the IceDock repository, taskbar view and CoreStartable, adds the read permission,
and includes the feature-specific Dagger module in ReferenceSystemUIModule.
The helper refuses unrecognized Android 17 SystemUI layouts.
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

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SYS="$AOSP_ROOT/frameworks/base/packages/SystemUI"
BP="$SYS/Android.bp"
MANIFEST="$SYS/AndroidManifest.xml"
REF_MODULE="$SYS/src/com/android/systemui/dagger/ReferenceSystemUIModule.java"
DEST_DIR="$SYS/src/com/android/systemui/iceos"
PERMISSION="com.iceos.permission.READ_DOCK_STATE"

for file in "$BP" "$MANIFEST" "$REF_MODULE"; do
  [[ -f "$file" ]] || { echo "Missing expected Android 17 SystemUI file: $file" >&2; exit 1; }
done
grep -Fq '"src/**/*.java"' "$BP" || {
  echo "Unsupported SystemUI Java source glob" >&2; exit 1;
}
grep -Fq 'SystemUICoreStartableModule.class' "$REF_MODULE" || {
  echo "ReferenceSystemUIModule does not expose the expected CoreStartable module" >&2
  exit 1
}

python3 - "$REF_MODULE" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
s = p.read_text(encoding="utf-8")
imp = "import com.android.systemui.iceos.IceDockStartableModule;\n"
if imp.strip() not in s:
    marker = "package com.android.systemui.dagger;"
    if marker not in s:
        raise SystemExit("Cannot find package declaration in ReferenceSystemUIModule")
    s = s.replace(marker, marker + "\n\n" + imp.rstrip(), 1)
if "IceDockStartableModule.class" not in s:
    marker = "SystemUICoreStartableModule.class,"
    if marker not in s:
        raise SystemExit("Cannot find CoreStartable module include anchor")
    s = s.replace(marker, marker + "\n        IceDockStartableModule.class,", 1)
p.write_text(s, encoding="utf-8")
PY

python3 - "$MANIFEST" "$PERMISSION" <<'PY'
import pathlib, sys, xml.etree.ElementTree as ET
p = pathlib.Path(sys.argv[1]); permission = sys.argv[2]
s = p.read_text(encoding="utf-8"); root = ET.fromstring(s)
name = "{http://schemas.android.com/apk/res/android}name"
if not any(n.tag == "uses-permission" and n.attrib.get(name) == permission for n in root):
    line = f'    <uses-permission android:name="{permission}" />\n'
    if "<application" not in s:
        raise SystemExit("SystemUI manifest has no application element")
    p.write_text(s.replace("<application", line + "    <application", 1), encoding="utf-8")
PY

mkdir -p "$DEST_DIR"
for file in IceDockRepository.java IceDockTaskbarView.java IceDockCoreStartable.java IceDockStartableModule.java; do
  src="$SOURCE_ROOT/platform/systemui/$file"
  dst="$DEST_DIR/$file"
  [[ -f "$src" ]] || { echo "Missing IceOS source: $src" >&2; exit 1; }
  if [[ -f "$dst" ]] && ! cmp -s "$src" "$dst"; then
    echo "Refusing to overwrite different file: $dst" >&2; exit 1
  fi
  cp "$src" "$dst"
done

echo "Integrated IceDock taskbar view model as a SystemUI CoreStartable."
echo "The view is not attached to a system window; task organizer actions are not installed."
