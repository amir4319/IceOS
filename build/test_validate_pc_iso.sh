#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/bin"
printf 'fixture' > "$TMP/iceos.iso"
cat > "$TMP/bin/file" <<'SH'
#!/usr/bin/env bash
echo 'ISO 9660 CD-ROM filesystem data'
SH
cat > "$TMP/bin/xorriso" <<'SH'
#!/usr/bin/env bash
args="$*"
if [[ "$args" == *"-report_el_torito"* ]]; then
  echo 'El Torito boot img : 1 BIOS y none'
  echo 'El Torito boot img : 2 UEFI y none'
else
  exit 1
fi
SH
chmod +x "$TMP/bin/file" "$TMP/bin/xorriso"
PATH="$TMP/bin:$PATH" bash "$ROOT/build/validate_pc_iso.sh" "$TMP/iceos.iso" >/dev/null

cat > "$TMP/bin/xorriso" <<'SH'
#!/usr/bin/env bash
echo 'El Torito boot img : 1 BIOS y none'
SH
if PATH="$TMP/bin:$PATH" bash "$ROOT/build/validate_pc_iso.sh" "$TMP/iceos.iso" >/dev/null 2>&1; then
  echo "FAIL: ISO without UEFI boot entry was accepted." >&2
  exit 1
fi

cat > "$TMP/bin/xorriso" <<'SH'
#!/usr/bin/env bash
echo 'El Torito boot img : 2 UEFI y none'
SH
if PATH="$TMP/bin:$PATH" bash "$ROOT/build/validate_pc_iso.sh" "$TMP/iceos.iso" >/dev/null 2>&1; then
  echo "FAIL: ISO without BIOS boot entry was accepted." >&2
  exit 1
fi

# Mentioning both architectures in unrelated report text must not satisfy the
# boot-entry checks: the labels must occur on actual El Torito entry records.
cat > "$TMP/bin/xorriso" <<'SH'
#!/usr/bin/env bash
echo 'Summary: BIOS and UEFI support expected by this test'
SH
if PATH="$TMP/bin:$PATH" bash "$ROOT/build/validate_pc_iso.sh" "$TMP/iceos.iso" >/dev/null 2>&1; then
  echo "FAIL: architecture names outside El Torito entry records were accepted." >&2
  exit 1
fi

cat > "$TMP/bin/xorriso" <<'SH'
#!/usr/bin/env bash
echo 'El Torito boot img : 1 BIOS y none'
echo 'Summary: UEFI boot is expected'
SH
if PATH="$TMP/bin:$PATH" bash "$ROOT/build/validate_pc_iso.sh" "$TMP/iceos.iso" >/dev/null 2>&1; then
  echo "FAIL: UEFI text outside an El Torito entry was accepted." >&2
  exit 1
fi

if PATH="$TMP/bin:$PATH" bash "$ROOT/build/validate_pc_iso.sh" "$TMP/missing.iso" >/dev/null 2>&1; then
  echo "FAIL: missing ISO was accepted." >&2
  exit 1
fi
echo "PC ISO validator fixture tests passed."
echo "NOTE: fixtures test the validator only; they are not bootable ISO images."
