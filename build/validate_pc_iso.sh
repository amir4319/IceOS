#!/usr/bin/env bash
set -Eeuo pipefail

ISO_PATH="${1:-}"
usage() {
  echo "Usage: validate_pc_iso.sh PATH_TO_ICEOS.iso"
  echo "Checks ISO9660 format, El Torito boot catalog, and UEFI fallback loader."
}
if [[ "${ISO_PATH}" == "--help" || "${ISO_PATH}" == "-h" ]]; then usage; exit 0; fi
if [[ -z "$ISO_PATH" || ! -s "$ISO_PATH" ]]; then
  echo "ERROR: a non-empty ISO file is required." >&2
  usage >&2
  exit 2
fi
command -v file >/dev/null 2>&1 || { echo "ERROR: file utility is required." >&2; exit 3; }
command -v xorriso >/dev/null 2>&1 || { echo "ERROR: xorriso is required." >&2; exit 3; }

DESCRIPTION="$(file -b "$ISO_PATH")"
if ! grep -Eqi 'ISO 9660|ISO image' <<<"$DESCRIPTION"; then
  echo "ERROR: input is not recognized as an ISO9660 image: $DESCRIPTION" >&2
  exit 4
fi

REPORT="$(mktemp)"
trap 'rm -f "$REPORT"' EXIT
xorriso -indev "$ISO_PATH" -report_el_torito plain >"$REPORT" 2>&1 || {
  cat "$REPORT" >&2
  echo "ERROR: xorriso could not read the El Torito boot catalog." >&2
  exit 5
}
if ! grep -Eqi 'El Torito|Boot catalog|boot img|boot image' "$REPORT"; then
  cat "$REPORT" >&2
  echo "ERROR: no El Torito boot entry was reported." >&2
  exit 6
fi

UEFI_LIST="$(xorriso -indev "$ISO_PATH" -find / -name BOOTX64.EFI -print 2>&1)" || {
  echo "$UEFI_LIST" >&2
  echo "ERROR: could not inspect ISO contents for the UEFI fallback loader." >&2
  exit 7
}
if ! grep -Eqi '(^|/)EFI/BOOT/BOOTX64\.EFI$' <<<"$UEFI_LIST"; then
  echo "$UEFI_LIST" >&2
  echo "ERROR: UEFI fallback loader EFI/BOOT/BOOTX64.EFI is missing." >&2
  exit 8
fi

echo "IceOS PC ISO structural validation passed."
echo "ISO: $ISO_PATH"
echo "Format: $DESCRIPTION"
echo "Boot catalog: present"
echo "UEFI fallback loader: present"
echo "LIMITATION: This is structural validation only. It does not prove that the ISO boots or that hardware works."
