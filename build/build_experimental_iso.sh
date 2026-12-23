#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BASE_ISO=""
PAYLOAD_DIR=""
OUTPUT=""

usage() {
  cat <<'USAGE'
Usage:
  bash build/build_experimental_iso.sh --base-iso FILE --payload-dir DIR [--output FILE]

Creates an experimental derivative ISO by adding a payload directory as /ICEOS
to an existing x86_64 ISO. Existing boot metadata is replayed by xorriso.

This does NOT install APKs into Android, modify system.sfs/system.img, or
guarantee that the base image boots. Use only a base ISO you are authorized
to modify. Test in a virtual machine before considering physical hardware.
USAGE
}

while (($#)); do
  case "$1" in
    --base-iso) [[ $# -ge 2 ]] || { echo "ERROR: --base-iso needs a file." >&2; exit 2; }; BASE_ISO="$2"; shift 2 ;;
    --payload-dir) [[ $# -ge 2 ]] || { echo "ERROR: --payload-dir needs a directory." >&2; exit 2; }; PAYLOAD_DIR="$2"; shift 2 ;;
    --output) [[ $# -ge 2 ]] || { echo "ERROR: --output needs a file path." >&2; exit 2; }; OUTPUT="$2"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "ERROR: unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ -n "$BASE_ISO" && -n "$PAYLOAD_DIR" ]] || { echo "ERROR: --base-iso and --payload-dir are required." >&2; usage >&2; exit 2; }
[[ -s "$BASE_ISO" ]] || { echo "ERROR: base ISO is missing or empty: $BASE_ISO" >&2; exit 1; }
[[ -d "$PAYLOAD_DIR" ]] || { echo "ERROR: payload directory does not exist: $PAYLOAD_DIR" >&2; exit 1; }
[[ -n "$(find "$PAYLOAD_DIR" -mindepth 1 -print -quit)" ]] || { echo "ERROR: payload directory is empty." >&2; exit 1; }
command -v xorriso >/dev/null 2>&1 || { echo "ERROR: xorriso is required." >&2; exit 1; }
command -v file >/dev/null 2>&1 || { echo "ERROR: file is required." >&2; exit 1; }
command -v realpath >/dev/null 2>&1 || { echo "ERROR: realpath is required." >&2; exit 1; }

# Resolve existing inputs and the output parent physically so symlinked
# directories cannot bypass the containment checks below.
BASE_ISO="$(realpath -e -- "$BASE_ISO")"
PAYLOAD_DIR="$(realpath -e -- "$PAYLOAD_DIR")"
if [[ -z "$OUTPUT" ]]; then OUTPUT="$(pwd)/IceOS-Experimental-x86_64.iso"; fi
mkdir -p -- "$(dirname -- "$OUTPUT")"
OUTPUT_PARENT="$(realpath -e -- "$(dirname -- "$OUTPUT")")"
OUTPUT="$OUTPUT_PARENT/$(basename -- "$OUTPUT")"

# ISO authoring tools may follow payload symlinks in tool-specific ways.
# Reject them rather than risk importing files outside the selected payload.
if find "$PAYLOAD_DIR" -type l -print -quit | grep -q .; then
  echo "ERROR: payload directory must not contain symbolic links." >&2
  exit 2
fi
[[ "$BASE_ISO" != "$OUTPUT" ]] || { echo "ERROR: output must not overwrite the base ISO." >&2; exit 2; }
# The mapped payload must not contain either input ISO or the output/staging
# directory; otherwise xorriso could recursively include large or changing files.
case "$BASE_ISO" in
  "$PAYLOAD_DIR"/*) echo "ERROR: base ISO must be outside the payload directory." >&2; exit 2 ;;
esac
case "$OUTPUT" in
  "$PAYLOAD_DIR"/*) echo "ERROR: output must be outside the payload directory." >&2; exit 2 ;;
esac
[[ ! -e "$OUTPUT" ]] || { echo "ERROR: refusing to overwrite existing output: $OUTPUT" >&2; exit 2; }

bash "$SCRIPT_DIR/validate_pc_iso.sh" "$BASE_ISO"

OUTPUT_PARENT="$(dirname "$OUTPUT")"
OUTPUT_NAME="$(basename "$OUTPUT")"
STAGING_DIR="$(mktemp -d "$OUTPUT_PARENT/.${OUTPUT_NAME}.iceos.XXXXXX")"
cleanup() { [[ -z "${STAGING_DIR:-}" ]] || rm -rf -- "$STAGING_DIR"; }
trap cleanup EXIT
STAGED_ISO="$STAGING_DIR/$OUTPUT_NAME"

echo "Adding payload as /ICEOS while preserving recognized boot metadata."
xorriso -indev "$BASE_ISO" -outdev "$STAGED_ISO" \
  -map "$PAYLOAD_DIR" /ICEOS \
  -boot_image any replay \
  -commit -end

bash "$SCRIPT_DIR/validate_pc_iso.sh" "$STAGED_ISO"
# Publish only the validated image; ln is atomic and refuses to replace
# a destination that appeared while the image was being built.
ln -- "$STAGED_ISO" "$OUTPUT" || {
  echo "ERROR: could not publish ISO; destination may already exist: $OUTPUT" >&2
  exit 1
}
sha256sum "$OUTPUT"
rm -rf -- "$STAGING_DIR"
STAGING_DIR=""
echo "Experimental derivative ISO created: $OUTPUT"
echo "NOTE: payload files are stored under /ICEOS; they are not automatically installed into Android."
