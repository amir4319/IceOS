#!/usr/bin/env bash
set -Eeuo pipefail

APK_DIR=""
OUTPUT_DIR=""

usage() {
  cat <<'USAGE'
Usage:
  bash build/prepare_iso_payload.sh --apk-dir DIR --output-dir DIR

Validates prebuilt APKs with Android aapt, requires apksigner signature verification by default (or accepts
--allow-unsigned for explicitly marked development builds), copies
them into OUTPUT_DIR/APKS, and writes SHA-256/package metadata.

This creates a data payload only. It does not install apps into Android,
change system permissions, or make an ISO bootable.
USAGE
}

ALLOW_UNSIGNED=0
while (($#)); do
  case "$1" in
    --apk-dir) [[ $# -ge 2 ]] || { echo "ERROR: --apk-dir needs a directory." >&2; exit 2; }; APK_DIR="$2"; shift 2 ;;
    --output-dir) [[ $# -ge 2 ]] || { echo "ERROR: --output-dir needs a directory." >&2; exit 2; }; OUTPUT_DIR="$2"; shift 2 ;;
    --allow-unsigned) ALLOW_UNSIGNED=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "ERROR: unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ -n "$APK_DIR" && -n "$OUTPUT_DIR" ]] || { echo "ERROR: --apk-dir and --output-dir are required." >&2; usage >&2; exit 2; }
[[ -d "$APK_DIR" ]] || { echo "ERROR: APK directory does not exist: $APK_DIR" >&2; exit 1; }
mapfile -d '' APKS < <(find "$APK_DIR" -maxdepth 1 -type f -name '*.apk' -print0 | sort -z)
(("${#APKS[@]}" > 0)) || { echo "ERROR: no APK files found in $APK_DIR" >&2; exit 1; }

OUTPUT_NAME="$(basename -- "$OUTPUT_DIR")"
OUTPUT_PARENT="$(dirname -- "$OUTPUT_DIR")"
[[ "$OUTPUT_NAME" != "." && "$OUTPUT_NAME" != "/" ]] || { echo "ERROR: invalid output directory." >&2; exit 2; }
mkdir -p "$OUTPUT_PARENT"
OUTPUT_PARENT="$(cd "$OUTPUT_PARENT" && pwd)"
OUTPUT_DIR="$OUTPUT_PARENT/$OUTPUT_NAME"
if [[ -e "$OUTPUT_DIR" ]]; then
  [[ -d "$OUTPUT_DIR" ]] || { echo "ERROR: output path exists and is not a directory." >&2; exit 1; }
  if find "$OUTPUT_DIR" -mindepth 1 -maxdepth 1 -print -quit | grep -q .; then
    echo "ERROR: output directory must be empty; refusing to overwrite existing files." >&2
    exit 1
  fi
fi

command -v aapt >/dev/null 2>&1 || { echo "ERROR: Android aapt is required on PATH." >&2; exit 1; }
if (( ALLOW_UNSIGNED == 0 )); then
  command -v apksigner >/dev/null 2>&1 || { echo "ERROR: apksigner is required; use --allow-unsigned only for local development." >&2; exit 1; }
fi

STAGING_DIR="$(mktemp -d "$OUTPUT_PARENT/.${OUTPUT_NAME}.iceos.XXXXXX")"
cleanup() { [[ -z "${STAGING_DIR:-}" ]] || rm -rf -- "$STAGING_DIR"; }
trap cleanup EXIT
mkdir "$STAGING_DIR/APKS"
APK_DIR="$(cd "$APK_DIR" && pwd)"
MANIFEST="$STAGING_DIR/iceos-apks.tsv"
: > "$MANIFEST"
printf 'file\tpackage\tsha256\tsignature\n' >> "$MANIFEST"

declare -A SEEN_PACKAGES=()
for apk in "${APKS[@]}"; do
  filename="$(basename "$apk")"
  [[ "$filename" =~ ^[A-Za-z0-9._-]+\.apk$ ]] || { echo "ERROR: unsafe APK filename: $filename" >&2; exit 1; }
  badging="$(aapt dump badging "$apk" 2>/dev/null)" || { echo "ERROR: aapt cannot read APK: $filename" >&2; exit 1; }
  package="$(sed -n "s/^package: name='\([^']*\)'.*/\1/p" <<<"$badging" | head -n1)"
  [[ "$package" =~ ^[A-Za-z][A-Za-z0-9_]*(\.[A-Za-z][A-Za-z0-9_]*)+$ ]] || { echo "ERROR: invalid or missing package name in $filename" >&2; exit 1; }
  if [[ -n "${SEEN_PACKAGES[$package]:-}" ]]; then
    echo "ERROR: duplicate Android package name '$package' in $filename and ${SEEN_PACKAGES[$package]}." >&2
    exit 1
  fi
  SEEN_PACKAGES["$package"]="$filename"
  signature="unsigned-development"
  if (( ALLOW_UNSIGNED == 0 )); then
    apksigner verify --verbose "$apk" >/dev/null 2>&1 || { echo "ERROR: APK signature verification failed: $filename" >&2; exit 1; }
    signature="verified"
  fi
  destination="$STAGING_DIR/APKS/$filename"
  [[ ! -e "$destination" ]] || { echo "ERROR: duplicate APK filename: $filename" >&2; exit 1; }
  cp -- "$apk" "$destination"
  digest="$(sha256sum "$destination" | awk '{print $1}')"
  printf '%s\t%s\t%s\t%s\n' "$filename" "$package" "$digest" "$signature" >> "$MANIFEST"
done

cat > "$STAGING_DIR/README.txt" <<'NOTICE'
IceOS prebuilt APK payload
==========================
APK files are stored in APKS/. iceos-apks.tsv records package names,
SHA-256 digests, and signature verification status.

This directory is a transport payload only. It is not an Android system
overlay and does not install apps or grant privileged permissions.
A base-image-specific installer integration is required.
NOTICE

if [[ -d "$OUTPUT_DIR" ]]; then rmdir -- "$OUTPUT_DIR"; fi
# -T prevents a concurrently-created destination directory from receiving
# the staging directory as a nested child.
mv -T -- "$STAGING_DIR" "$OUTPUT_DIR"
STAGING_DIR=""
echo "Prepared ${#APKS[@]} APK(s) in $OUTPUT_DIR"
echo "Manifest: $OUTPUT_DIR/iceos-apks.tsv"
