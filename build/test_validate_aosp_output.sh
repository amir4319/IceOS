#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
VALIDATOR="$SCRIPT_DIR/validate_aosp_output.sh"
TMP_ROOT="$(mktemp -d)"
trap 'rm -rf "$TMP_ROOT"' EXIT

# Missing product directory must fail.
if bash "$VALIDATOR" "$TMP_ROOT/missing" >/dev/null 2>&1; then
  echo "FAIL: validator accepted a missing product directory." >&2
  exit 1
fi

# Product directory without system.img must fail.
mkdir -p "$TMP_ROOT/no-image"
if bash "$VALIDATOR" "$TMP_ROOT/no-image" >/dev/null 2>&1; then
  echo "FAIL: validator accepted a product directory without system.img." >&2
  exit 1
fi

# A non-empty system.img should pass the structural check.
mkdir -p "$TMP_ROOT/valid"
printf 'test-image-placeholder\n' > "$TMP_ROOT/valid/system.img"
bash "$VALIDATOR" "$TMP_ROOT/valid" >/dev/null

echo "Generic PC product output validator tests passed."
echo "NOTE: The fixture is a placeholder, not a bootable Android image."
