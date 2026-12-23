#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
OUTPUT_DIR="$ROOT/out/preview-apks"
ANDROID_HOME="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
PLATFORM_VERSION="${ICEOS_ANDROID_PLATFORM:-android-35}"
BUILD_TOOLS_VERSION="${ICEOS_BUILD_TOOLS_VERSION:-}"

usage() {
  cat <<'USAGE'
Usage: bash build/build_preview_apks.sh [--output DIRECTORY]

Builds unsigned-source, debug-signed installable APK previews for the eight
IceOS app modules. These are ordinary user apps, not platform-signed system
apps and not an AOSP/Soong product image.
USAGE
}

while (($#)); do
  case "$1" in
    --output)
      [[ $# -ge 2 ]] || { echo "ERROR: --output needs a directory." >&2; exit 2; }
      OUTPUT_DIR="$2"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "ERROR: unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ -n "$ANDROID_HOME" && -d "$ANDROID_HOME" ]] || {
  echo "ERROR: set ANDROID_HOME or ANDROID_SDK_ROOT to an installed Android SDK." >&2
  exit 1
}
ANDROID_JAR="$ANDROID_HOME/platforms/$PLATFORM_VERSION/android.jar"
[[ -s "$ANDROID_JAR" ]] || { echo "ERROR: missing Android platform: $ANDROID_JAR" >&2; exit 1; }

if [[ -z "$BUILD_TOOLS_VERSION" ]]; then
  BUILD_TOOLS_VERSION="$(find "$ANDROID_HOME/build-tools" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' 2>/dev/null | sort -V | tail -n 1)"
fi
TOOLS="$ANDROID_HOME/build-tools/$BUILD_TOOLS_VERSION"
for tool in aapt2 d8 apksigner; do
  [[ -x "$TOOLS/$tool" ]] || { echo "ERROR: missing Android build tool: $TOOLS/$tool" >&2; exit 1; }
done
command -v javac >/dev/null
command -v zip >/dev/null
command -v keytool >/dev/null
command -v sha256sum >/dev/null

mkdir -p "$OUTPUT_DIR"
OUTPUT_DIR="$(cd "$OUTPUT_DIR" && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf -- "$WORK"' EXIT
KEYSTORE="$WORK/iceos-preview-debug.keystore"
keytool -genkeypair -noprompt -keystore "$KEYSTORE" -storepass android \
  -keypass android -alias iceos-preview -dname "CN=IceOS Preview,O=IceOS,C=US" \
  -keyalg RSA -keysize 2048 -validity 10000 >/dev/null 2>&1

modules=(IceHome IceExplorer IceSettings IceDock IceControlCenter IceNotes IcePDF IceWindow)
for module in "${modules[@]}"; do
  MODULE_DIR="$ROOT/apps/$module"
  MANIFEST="$MODULE_DIR/AndroidManifest.xml"
  [[ -s "$MANIFEST" ]] || { echo "ERROR: missing manifest for $module" >&2; exit 1; }
  mapfile -d '' SOURCES < <(find "$MODULE_DIR/src" -type f -name '*.java' -print0 | sort -z)
  (("${#SOURCES[@]}" > 0)) || { echo "ERROR: no Java sources for $module" >&2; exit 1; }

  MODULE_WORK="$WORK/$module"
  mkdir -p "$MODULE_WORK/classes" "$MODULE_WORK/dex"
  echo "Compiling $module"
  javac -encoding UTF-8 -source 8 -target 8 -classpath "$ANDROID_JAR" \
    -d "$MODULE_WORK/classes" "${SOURCES[@]}"

  "$TOOLS/aapt2" link -o "$MODULE_WORK/unsigned.apk" \
    --manifest "$MANIFEST" -I "$ANDROID_JAR" \
    --min-sdk-version 29 --target-sdk-version 35 \
    --version-code 1 --version-name "0.1.0-preview"

  mapfile -d '' CLASS_FILES < <(find "$MODULE_WORK/classes" -type f -name '*.class' -print0 | sort -z)
  (("${#CLASS_FILES[@]}" > 0)) || { echo "ERROR: no compiled classes for $module" >&2; exit 1; }
  "$TOOLS/d8" --lib "$ANDROID_JAR" --min-api 29 --output "$MODULE_WORK/dex" "${CLASS_FILES[@]}"
  [[ -s "$MODULE_WORK/dex/classes.dex" ]] || { echo "ERROR: D8 produced no classes.dex for $module" >&2; exit 1; }
  (cd "$MODULE_WORK/dex" && zip -q "$MODULE_WORK/unsigned.apk" classes.dex)

  APK="$OUTPUT_DIR/$module-preview.apk"
  "$TOOLS/apksigner" sign --ks "$KEYSTORE" --ks-key-alias iceos-preview \
    --ks-pass pass:android --key-pass pass:android --out "$APK" "$MODULE_WORK/unsigned.apk"
  "$TOOLS/apksigner" verify --verbose "$APK" >/dev/null
  echo "Created $APK"
done

(
  cd "$OUTPUT_DIR"
  sha256sum ./*-preview.apk > SHA256SUMS
)
echo "All eight IceOS preview APKs built and signature-verified."
echo "These APKs are preview builds; platform integration and AOSP product builds remain separate."
