#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# Missing source tree must fail safely.
mkdir -p "$TMP/empty"
if bash "$SCRIPT_DIR/integrate_systemui_dock_client.sh" --aosp-root "$TMP/empty" >/dev/null 2>&1; then
  echo "Integration unexpectedly accepted an incomplete AOSP tree" >&2
  exit 1
fi

SYS="$TMP/aosp/frameworks/base/packages/SystemUI"
mkdir -p "$SYS"
cat > "$SYS/Android.bp" <<'BP'
android_library {
    name: "SystemUI-core",
    srcs: [
        "src/**/*.kt",
        "src/**/*.java",
    ],
}
BP
cat > "$SYS/AndroidManifest.xml" <<'XML'
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    package="com.android.systemui">
    <application android:label="SystemUI" />
</manifest>
XML
printf '%s\n' 'upstream sentinel' > "$TMP/aosp/frameworks/base/UPSTREAM_SENTINEL"

bash "$SCRIPT_DIR/integrate_systemui_dock_client.sh" --aosp-root "$TMP/aosp"
DEST="$SYS/src/com/android/systemui/iceos/IceDockRepository.java"
test -f "$DEST"
cmp "$REPO_ROOT/platform/systemui/IceDockRepository.java" "$DEST"
python3 - "$SYS/AndroidManifest.xml" <<'PY'
import sys, xml.etree.ElementTree as ET
root = ET.parse(sys.argv[1]).getroot()
name = "{http://schemas.android.com/apk/res/android}name"
matches = [node for node in root if node.tag == "uses-permission"
           and node.attrib.get(name) == "com.iceos.permission.READ_DOCK_STATE"]
assert len(matches) == 1, f"expected one permission declaration, got {len(matches)}"
PY

# Re-running is idempotent.
before="$(sha256sum "$SYS/AndroidManifest.xml" | cut -d' ' -f1)"
bash "$SCRIPT_DIR/integrate_systemui_dock_client.sh" --aosp-root "$TMP/aosp"
after="$(sha256sum "$SYS/AndroidManifest.xml" | cut -d' ' -f1)"
test "$before" = "$after"
grep -q 'upstream sentinel' "$TMP/aosp/frameworks/base/UPSTREAM_SENTINEL"

# Unsupported source layout must be rejected before manifest mutation.
mkdir -p "$TMP/unsupported/frameworks/base/packages/SystemUI"
UNSUPPORTED="$TMP/unsupported/frameworks/base/packages/SystemUI"
printf '%s\n' 'android_library { name: "SystemUI-core", srcs: ["src/**/*.kt"], }' > "$UNSUPPORTED/Android.bp"
cp "$SYS/AndroidManifest.xml" "$UNSUPPORTED/AndroidManifest.xml"
if bash "$SCRIPT_DIR/integrate_systemui_dock_client.sh" --aosp-root "$TMP/unsupported" >/dev/null 2>&1; then
  echo "Integration unexpectedly accepted unsupported SystemUI source layout" >&2
  exit 1
fi
cmp "$SYS/AndroidManifest.xml" "$UNSUPPORTED/AndroidManifest.xml"

# Reject symlinked SystemUI parents and source descendants before any write.
for relative in \
  "frameworks" \
  "frameworks/base" \
  "frameworks/base/packages" \
  "frameworks/base/packages/SystemUI" \
  "frameworks/base/packages/SystemUI/src" \
  "frameworks/base/packages/SystemUI/src/com" \
  "frameworks/base/packages/SystemUI/src/com/android" \
  "frameworks/base/packages/SystemUI/src/com/android/systemui"; do
  SYMLINK_AOSP="$TMP/symlink-aosp-${relative//\//-}"
  OUTSIDE="$TMP/outside-${relative//\//-}"
  TARGET="$SYMLINK_AOSP/$relative"
  mkdir -p "$OUTSIDE" "$(dirname "$TARGET")"
  ln -s "$OUTSIDE" "$TARGET"
  printf '%s\n' 'outside SystemUI sentinel' > "$OUTSIDE/KEEP_ME"
  if bash "$SCRIPT_DIR/integrate_systemui_dock_client.sh" --aosp-root "$SYMLINK_AOSP" >/dev/null 2>&1; then
    echo "Integration unexpectedly accepted symlinked path: $relative" >&2
    exit 1
  fi
  grep -q 'outside SystemUI sentinel' "$OUTSIDE/KEEP_ME"
  test "$(find "$OUTSIDE" -mindepth 1 -maxdepth 1 | wc -l)" -eq 1
done

# Reject a symlink used as the AOSP root itself.
ROOT_LINK="$TMP/aosp-root-link"
ROOT_OUTSIDE="$TMP/aosp-root-outside"
mkdir -p "$ROOT_OUTSIDE"
ln -s "$ROOT_OUTSIDE" "$ROOT_LINK"
if bash "$SCRIPT_DIR/integrate_systemui_dock_client.sh" --aosp-root "$ROOT_LINK" >/dev/null 2>&1; then
  echo "Integration unexpectedly accepted a symlinked AOSP root" >&2
  exit 1
fi
test "$(find "$ROOT_OUTSIDE" -mindepth 1 -maxdepth 1 | wc -l)" -eq 0

# Reject symlinked build metadata and the final destination paths as well.
for relative in \
  "frameworks/base/packages/SystemUI/Android.bp" \
  "frameworks/base/packages/SystemUI/AndroidManifest.xml" \
  "frameworks/base/packages/SystemUI/src/com/android/systemui/iceos" \
  "frameworks/base/packages/SystemUI/src/com/android/systemui/iceos/IceDockRepository.java"; do
  SYMLINK_AOSP="$TMP/symlink-leaf-${relative//\//-}"
  OUTSIDE="$TMP/outside-leaf-${relative//\//-}"
  TARGET="$SYMLINK_AOSP/$relative"
  mkdir -p "$OUTSIDE" "$(dirname "$TARGET")"
  if [[ "$relative" == */Android.bp ]]; then
    printf '%s\\n' 'android_library { name: "SystemUI-core", srcs: ["src/**/*.java"], }' > "$OUTSIDE/KEEP_ME"
  else
    printf '%s\\n' 'outside SystemUI sentinel' > "$OUTSIDE/KEEP_ME"
  fi
  ln -s "$OUTSIDE" "$TARGET"
  if bash "$SCRIPT_DIR/integrate_systemui_dock_client.sh" --aosp-root "$SYMLINK_AOSP" >/dev/null 2>&1; then
    echo "Integration unexpectedly accepted symlinked leaf: $relative" >&2
    exit 1
  fi
  test -f "$OUTSIDE/KEEP_ME"
done

echo "IceOS SystemUI client integration test passed."
