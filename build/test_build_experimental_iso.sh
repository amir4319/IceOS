#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/build/build_experimental_iso.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

if bash "$SCRIPT" --help >/dev/null; then :; else exit 1; fi
if bash "$SCRIPT" --base-iso "$TMP/missing.iso" --payload-dir "$TMP" >/dev/null 2>&1; then
  echo "ERROR: missing base ISO was accepted." >&2; exit 1
fi
printf 'synthetic base ISO fixture\\n' > "$TMP/base.iso"
mkdir "$TMP/payload"
if bash "$SCRIPT" --base-iso "$TMP/base.iso" --payload-dir "$TMP/payload" >/dev/null 2>&1; then
  echo "ERROR: empty payload was accepted." >&2; exit 1
fi

mkdir -p "$TMP/bin" "$TMP/payload"
printf 'payload\n' > "$TMP/payload/README.txt"
cat > "$TMP/bin/file" <<'FILE'
#!/usr/bin/env bash
echo 'ISO 9660 CD-ROM filesystem data'
FILE
cat > "$TMP/bin/xorriso" <<'XORRISO'
#!/usr/bin/env bash
args="$*"
if [[ "$args" == *"-report_el_torito"* ]]; then
  echo 'El Torito boot img : 1 BIOS y none'
  echo 'El Torito boot img : 2 UEFI y none'
  exit 0
fi
out=""
while (($#)); do
  if [[ "$1" == "-outdev" ]]; then out="$2"; shift 2; else shift; fi
done
[[ -n "$out" ]] || exit 3
if [[ "${FAIL_XORRISO:-0}" == 1 ]]; then exit 9; fi
printf 'synthetic iso fixture\n' > "$out"
XORRISO
chmod +x "$TMP/bin/file" "$TMP/bin/xorriso"

PATH="$TMP/bin:$PATH" bash "$SCRIPT" --base-iso "$TMP/base.iso" --payload-dir "$TMP/payload" --output "$TMP/result.iso" >/dev/null
[[ -s "$TMP/result.iso" ]]

# Reject output nested in the mapped payload: staging there would make xorriso
# see its own temporary work directory as part of the payload.
if PATH="$TMP/bin:$PATH" bash "$SCRIPT" --base-iso "$TMP/base.iso" --payload-dir "$TMP/payload" --output "$TMP/payload/nested.iso" >/dev/null 2>&1; then
  echo "ERROR: output nested in payload directory was accepted." >&2; exit 1
fi
# Reject a base image inside the payload rather than silently embedding it.
cp "$TMP/base.iso" "$TMP/payload/base.iso"
if PATH="$TMP/bin:$PATH" bash "$SCRIPT" --base-iso "$TMP/payload/base.iso" --payload-dir "$TMP/payload" --output "$TMP/nested-base.iso" >/dev/null 2>&1; then
  echo "ERROR: base ISO nested in payload directory was accepted." >&2; exit 1
fi
rm "$TMP/payload/base.iso"

# Canonical paths must catch output paths reached through a symlinked parent.
mkdir -p "$TMP/alias-parent"
ln -s "$TMP/payload" "$TMP/alias-parent/payload-link"
if PATH="$TMP/bin:$PATH" bash "$SCRIPT" --base-iso "$TMP/base.iso" --payload-dir "$TMP/payload" --output "$TMP/alias-parent/payload-link/hidden.iso" >/dev/null 2>&1; then
  echo "ERROR: output nested through a symlinked payload parent was accepted." >&2; exit 1
fi

# Symlinks inside the mapped payload are rejected instead of being followed
# with implementation-dependent xorriso behavior.
ln -s "$TMP/base.iso" "$TMP/payload/base-link.iso"
if PATH="$TMP/bin:$PATH" bash "$SCRIPT" --base-iso "$TMP/base.iso" --payload-dir "$TMP/payload" --output "$TMP/symlink-payload.iso" >/dev/null 2>&1; then
  echo "ERROR: payload containing a symlink was accepted." >&2; exit 1
fi
rm "$TMP/payload/base-link.iso"
[[ -z "$(find "$TMP" -maxdepth 1 -name '.result.iso.iceos.*' -print -quit)" ]]

mkdir -p "$TMP/fail-bin"
cp "$TMP/bin/file" "$TMP/fail-bin/file"
cp "$TMP/bin/xorriso" "$TMP/fail-bin/xorriso"
if PATH="$TMP/fail-bin:$PATH" FAIL_XORRISO=1 bash "$SCRIPT" --base-iso "$TMP/base.iso" --payload-dir "$TMP/payload" --output "$TMP/failed.iso" >/dev/null 2>&1; then
  echo "ERROR: failed ISO build was accepted." >&2; exit 1
fi
[[ ! -e "$TMP/failed.iso" ]]
[[ -z "$(find "$TMP" -maxdepth 1 -name '.failed.iso.iceos.*' -print -quit)" ]]

printf 'keep\n' > "$TMP/existing.iso"
if PATH="$TMP/bin:$PATH" bash "$SCRIPT" --base-iso "$TMP/base.iso" --payload-dir "$TMP/payload" --output "$TMP/existing.iso" >/dev/null 2>&1; then
  echo "ERROR: existing output was overwritten." >&2; exit 1
fi
grep -qx 'keep' "$TMP/existing.iso"
echo "Experimental ISO argument, atomic publication, and cleanup tests passed."
