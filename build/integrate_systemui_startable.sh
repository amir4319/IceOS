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
[[ -d "$AOSP_ROOT" ]] || { echo "AOSP root does not exist: $AOSP_ROOT" >&2; exit 1; }
AOSP_ROOT="$(realpath -e -- "$AOSP_ROOT")"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SYS="$AOSP_ROOT/frameworks/base/packages/SystemUI"
BP="$SYS/Android.bp"
MANIFEST="$SYS/AndroidManifest.xml"
REF_MODULE="$SYS/src/com/android/systemui/dagger/ReferenceSystemUIModule.java"
DEST_DIR="$SYS/src/com/android/systemui/iceos"
PERMISSION="com.iceos.permission.READ_DOCK_STATE"

# Refuse symlinks in every AOSP path that this integration reads or writes.
for path in "$AOSP_ROOT/frameworks" "$AOSP_ROOT/frameworks/base" \
            "$AOSP_ROOT/frameworks/base/packages" "$SYS" "$SYS/src" \
            "$SYS/src/com" "$SYS/src/com/android" \
            "$SYS/src/com/android/systemui" "$SYS/src/com/android/systemui/dagger" \
            "$DEST_DIR" "$BP" "$MANIFEST" "$REF_MODULE"; do
  if [[ -L "$path" ]]; then
    echo "Refusing symlinked SystemUI integration path: $path" >&2
    exit 1
  fi
done

for file in "$BP" "$MANIFEST" "$REF_MODULE"; do
  [[ -f "$file" ]] || { echo "Missing expected Android 17 SystemUI file: $file" >&2; exit 1; }
done
for file in IceDockRepository.java IceDockTaskbarView.java IceDockCoreStartable.java IceDockStartableModule.java; do
  [[ -f "$SOURCE_ROOT/platform/systemui/$file" ]] || {
    echo "Missing IceOS source: $SOURCE_ROOT/platform/systemui/$file" >&2
    exit 1
  }
  if [[ -e "$DEST_DIR/$file" ]] && ! cmp -s "$SOURCE_ROOT/platform/systemui/$file" "$DEST_DIR/$file"; then
    echo "Refusing to overwrite different file: $DEST_DIR/$file" >&2
    exit 1
  fi
done

grep -Fq '"src/**/*.java"' "$BP" || {
  echo "Unsupported SystemUI Java source glob" >&2; exit 1;
}
grep -Fq 'SystemUICoreStartableModule.class' "$REF_MODULE" || {
  echo "ReferenceSystemUIModule does not expose the expected CoreStartable module" >&2
  exit 1
}

# Validate both source documents before changing either one.
python3 - "$REF_MODULE" "$MANIFEST" "$PERMISSION" <<'PY'
import pathlib, sys, xml.etree.ElementTree as ET
ref = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8")
manifest = pathlib.Path(sys.argv[2]).read_text(encoding="utf-8")
permission = sys.argv[3]
if "package com.android.systemui.dagger;" not in ref:
    raise SystemExit("Cannot find package declaration in ReferenceSystemUIModule")
if "SystemUICoreStartableModule.class," not in ref and "IceDockStartableModule.class" not in ref:
    raise SystemExit("Cannot find CoreStartable module include anchor")
root = ET.fromstring(manifest)
if "<application" not in manifest:
    raise SystemExit("SystemUI manifest has no application element")
PY

python3 - "$REF_MODULE" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
s = p.read_text(encoding="utf-8")
imp = "import com.android.systemui.iceos.IceDockStartableModule;"
if imp not in s:
    marker = "package com.android.systemui.dagger;"
    s = s.replace(marker, marker + "\n\n" + imp, 1)
if "IceDockStartableModule.class" not in s:
    marker = "SystemUICoreStartableModule.class,"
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
    p.write_text(s.replace("<application", line + "    <application", 1), encoding="utf-8")
PY

mkdir -p "$DEST_DIR"
for file in IceDockRepository.java IceDockTaskbarView.java IceDockCoreStartable.java IceDockStartableModule.java; do
  cp "$SOURCE_ROOT/platform/systemui/$file" "$DEST_DIR/$file"
done

echo "Integrated IceDock CoreStartable and its signature-permission client into SystemUI."
echo "SystemUI compilation and runtime taskbar visibility still require full AOSP validation."
