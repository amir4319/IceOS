#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  bash build/integrate_systemui_dock_client.sh --aosp-root PATH

Stages IceDockRepository.java into frameworks/base/packages/SystemUI and adds
the signature permission declaration to SystemUI's manifest. It requires the
SystemUI Android.bp to compile src/**/*.java and refuses unknown layouts.
It does not wire the repository into SystemUI startup or add task management.
USAGE
}

AOSP_ROOT=""
while (($#)); do
  case "$1" in
    --aosp-root)
      [[ $# -ge 2 ]] || { echo "Missing path after --aosp-root" >&2; exit 2; }
      AOSP_ROOT="$2"
      shift 2
      ;;
    --help|-h) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ -n "$AOSP_ROOT" ]] || { echo "--aosp-root is required" >&2; exit 2; }
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SYSTEMUI="$AOSP_ROOT/frameworks/base/packages/SystemUI"
BP="$SYSTEMUI/Android.bp"
MANIFEST="$SYSTEMUI/AndroidManifest.xml"
SOURCE="$SOURCE_ROOT/platform/systemui/IceDockRepository.java"
DEST_DIR="$SYSTEMUI/src/com/android/systemui/iceos"
DEST="$DEST_DIR/IceDockRepository.java"
PERMISSION='com.iceos.permission.READ_DOCK_STATE'

# Never read or write through symlinked SystemUI parents or destination paths.
for path in "$AOSP_ROOT" "$AOSP_ROOT/frameworks" "$AOSP_ROOT/frameworks/base" \
            "$AOSP_ROOT/frameworks/base/packages" "$SYSTEMUI" \
            "$SYSTEMUI/src" "$SYSTEMUI/src/com" \
            "$SYSTEMUI/src/com/android" "$SYSTEMUI/src/com/android/systemui" \
            "$DEST_DIR" "$BP" "$MANIFEST" "$DEST"; do
  if [[ -L "$path" ]]; then
    echo "Refusing symlinked SystemUI integration path: $path" >&2
    exit 1
  fi
done

[[ -f "$BP" && -f "$MANIFEST" ]] || {
  echo "Missing SystemUI Android.bp or AndroidManifest.xml under $SYSTEMUI" >&2
  exit 1
}
[[ -f "$SOURCE" ]] || { echo "Missing IceOS SystemUI client source" >&2; exit 1; }

# Only proceed when the selected branch's existing source glob includes Java files.
grep -Fq '"src/**/*.java"' "$BP" || {
  echo "Unsupported SystemUI source layout: expected src/**/*.java in Android.bp" >&2
  exit 1
}

# Check for conflicts before changing the AOSP manifest.
if [[ -f "$DEST" ]] && ! cmp -s "$SOURCE" "$DEST"; then
  echo "Refusing to overwrite a different existing file: $DEST" >&2
  exit 1
fi

python3 - "$MANIFEST" "$PERMISSION" <<'PY'
import pathlib, sys, xml.etree.ElementTree as ET
path = pathlib.Path(sys.argv[1])
permission = sys.argv[2]
text = path.read_text(encoding="utf-8")
root = ET.fromstring(text)
tag = "{http://schemas.android.com/apk/res/android}name"
if any(node.tag == "uses-permission" and node.attrib.get(tag) == permission
       for node in root):
    raise SystemExit(0)
if "<application" not in text:
    raise SystemExit("SystemUI manifest has no application element")
line = f'    <uses-permission android:name="{permission}" />\n'
path.write_text(text.replace("<application", line + "    <application", 1), encoding="utf-8")
PY

mkdir -p "$DEST_DIR"
cp "$SOURCE" "$DEST"
echo "Integrated IceDockRepository source and read permission into SystemUI."
echo "Next: build SystemUI and wire repository lifecycle into the selected desktop host."
echo "No SystemUI startup hook or task-management behavior was changed."
