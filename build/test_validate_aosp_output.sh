#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
VALIDATOR="$SCRIPT_DIR/validate_aosp_output.sh"
TMP_ROOT="$(mktemp -d)"
trap 'rm -rf -- "$TMP_ROOT"' EXIT
mkdir -p "$TMP_ROOT/bin"

# Deterministic file(1) fixture: classify by the Android sparse magic.
cat > "$TMP_ROOT/bin/file" <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail
[[ "${1:-}" == "-b" && "${2:-}" == "--" && -n "${3:-}" ]] || exit 2
if [[ "$(head -c 4 "$3" | od -An -tx1 | tr -d ' \n')" == "3aff26ed" ]]; then
  echo 'Android sparse image, version: 1.0'
elif grep -aq 'EXTFIXTURE' "$3"; then
  echo 'Linux rev 1.0 ext4 filesystem data'
else
  echo 'ASCII text'
fi
EOF
cat > "$TMP_ROOT/bin/e2fsck" <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail
printf '%s\n' "$@" > "${ICEOS_E2FSCK_LOG:?}"
exit "${ICEOS_E2FSCK_RESULT:-0}"
EOF
chmod +x "$TMP_ROOT/bin/file" "$TMP_ROOT/bin/e2fsck"
TEST_PATH="$TMP_ROOT/bin:$PATH"

# Missing product directory must fail.
if PATH="$TEST_PATH" bash "$VALIDATOR" "$TMP_ROOT/missing" >/dev/null 2>&1; then
  echo "FAIL: validator accepted a missing product directory." >&2
  exit 1
fi

# Product directory without system.img must fail.
mkdir -p "$TMP_ROOT/no-image"
if PATH="$TEST_PATH" bash "$VALIDATOR" "$TMP_ROOT/no-image" >/dev/null 2>&1; then
  echo "FAIL: validator accepted a product directory without system.img." >&2
  exit 1
fi

# A non-empty text placeholder must not be mistaken for a system image.
mkdir -p "$TMP_ROOT/not-image"
printf 'test-image-placeholder\\n' > "$TMP_ROOT/not-image/system.img"
if PATH="$TEST_PATH" bash "$VALIDATOR" "$TMP_ROOT/not-image" >/dev/null 2>&1; then
  echo "FAIL: validator accepted a text placeholder as system.img." >&2
  exit 1
fi

# A symlink to a recognized image must not pass the product artifact check.
mkdir -p "$TMP_ROOT/symlink-image"
ln -s "$TMP_ROOT/valid/system.img" "$TMP_ROOT/symlink-image/system.img"
if PATH="$TEST_PATH" bash "$VALIDATOR" "$TMP_ROOT/symlink-image" >/dev/null 2>&1; then
  echo "FAIL: validator accepted a symlinked system.img." >&2
  exit 1
fi

# A directory named system.img must not pass the product artifact check.
mkdir -p "$TMP_ROOT/directory-image/system.img"
if PATH="$TEST_PATH" bash "$VALIDATOR" "$TMP_ROOT/directory-image" >/dev/null 2>&1; then
  echo "FAIL: validator accepted a directory named system.img." >&2
  exit 1
fi

# A recognized Android sparse image fixture passes the format gate.
mkdir -p "$TMP_ROOT/valid"
python3 - "$TMP_ROOT/valid/system.img" <<'PY'
import struct
import sys
with open(sys.argv[1], "wb") as image:
    image.write(struct.pack("<I4H4I", 0xED26FF3A, 1, 0, 28, 12, 4, 2, 1, 0))
    image.write(struct.pack("<2H2I", 0xCAC1, 0, 2, 20))
    image.write(b"ABCDEFGH")
PY
PATH="$TEST_PATH" bash "$VALIDATOR" "$TMP_ROOT/valid" >/dev/null

# A sparse image with a truncated RAW payload must be rejected even when file(1) recognizes it.
mkdir -p "$TMP_ROOT/malformed"
cp "$TMP_ROOT/valid/system.img" "$TMP_ROOT/malformed/system.img"
truncate -s -1 "$TMP_ROOT/malformed/system.img"
if PATH="$TEST_PATH" bash "$VALIDATOR" "$TMP_ROOT/malformed" >/dev/null 2>&1; then
  echo "FAIL: validator accepted a truncated Android sparse image." >&2
  exit 1
fi

# Raw ext images can receive an explicit, read-only consistency check.
mkdir -p "$TMP_ROOT/ext-valid"
printf 'EXTFIXTURE\\n' > "$TMP_ROOT/ext-valid/system.img"
ICEOS_E2FSCK_LOG="$TMP_ROOT/e2fsck.log" ICEOS_CHECK_EXT_FS=1 PATH="$TEST_PATH" \
  bash "$VALIDATOR" "$TMP_ROOT/ext-valid" >/dev/null
grep -qx -- '-f' "$TMP_ROOT/e2fsck.log"
grep -qx -- '-n' "$TMP_ROOT/e2fsck.log"
grep -qx -- "$TMP_ROOT/ext-valid/system.img" "$TMP_ROOT/e2fsck.log"

# A failed read-only filesystem check must fail validation.
if ICEOS_E2FSCK_LOG="$TMP_ROOT/e2fsck-fail.log" ICEOS_E2FSCK_RESULT=4 ICEOS_CHECK_EXT_FS=1 PATH="$TEST_PATH" \
  bash "$VALIDATOR" "$TMP_ROOT/ext-valid" >/dev/null 2>&1; then
  echo "FAIL: validator accepted an ext image rejected by e2fsck." >&2
  exit 1
fi

# Without the opt-in flag, ext images remain type-checked without running e2fsck.
rm -f "$TMP_ROOT/e2fsck-skipped.log"
ICEOS_E2FSCK_LOG="$TMP_ROOT/e2fsck-skipped.log" PATH="$TEST_PATH" \
  bash "$VALIDATOR" "$TMP_ROOT/ext-valid" >/dev/null
[[ ! -e "$TMP_ROOT/e2fsck-skipped.log" ]]

echo "Generic PC product output validator tests passed."
echo "NOTE: Format identification is mocked; this fixture is not a bootable Android image."
