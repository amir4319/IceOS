#!/usr/bin/env bash
set -Eeuo pipefail

ISO=""
usage() {
  cat <<'USAGE'
Usage:
  bash build/inspect_base_iso.sh --iso FILE

Lists the contents and boot metadata of an existing ISO without extracting,
modifying, or executing anything. Reports likely Android system/boot payloads.
This is reconnaissance only; it does not certify that the image is safe or boots.
USAGE
}
while (($#)); do
  case "$1" in
    --iso) [[ $# -ge 2 ]] || { echo "ERROR: --iso needs a file." >&2; exit 2; }; ISO="$2"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "ERROR: unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done
[[ -n "$ISO" ]] || { echo "ERROR: --iso is required." >&2; usage >&2; exit 2; }
[[ -s "$ISO" ]] || { echo "ERROR: ISO is missing or empty: $ISO" >&2; exit 1; }
command -v xorriso >/dev/null 2>&1 || { echo "ERROR: xorriso is required." >&2; exit 1; }
command -v file >/dev/null 2>&1 || { echo "ERROR: file is required." >&2; exit 1; }

DESC="$(file -b "$ISO")"
grep -Eqi 'ISO 9660|ISO image' <<<"$DESC" || { echo "ERROR: not recognized as ISO9660: $DESC" >&2; exit 1; }
REPORT="$(mktemp)"
trap 'rm -f "$REPORT"' EXIT

echo "=== Image ==="
printf 'Path: %s\nType: %s\n' "$ISO" "$DESC"
sha256sum "$ISO"

echo
echo "=== Boot catalog ==="
xorriso -indev "$ISO" -report_el_torito plain 2>&1

echo
echo "=== Filesystem entries ==="
xorriso -indev "$ISO" -find / -type f -exec lsdl >"$REPORT" 2>&1 || {
  cat "$REPORT" >&2
  echo "ERROR: xorriso could not enumerate the ISO filesystem." >&2
  exit 1
}
cat "$REPORT"

echo
echo "=== Android/boot payload candidates ==="
if grep -Eai '(^|[/ ])(system([._-](sfs|img|ext4|raw))?|vendor([._-](sfs|img|ext4|raw))?|product([._-](sfs|img|ext4|raw))?|initrd([._-].*)?|ramdisk([._-].*)?|kernel|bzImage|vmlinuz|boot.img|grub.cfg)([ /:]|$)' "$REPORT"; then
  echo "Candidates listed above require format-specific inspection before integration."
else
  echo "No common Android system/boot filenames detected; manual format review required."
fi

echo
echo "LIMITATION: This report does not unpack files, verify signatures, establish provenance, or prove bootability."
