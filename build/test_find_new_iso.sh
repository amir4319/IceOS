#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
OUT="$TMP/product"
mkdir -p "$OUT/nested"
printf old > "$OUT/stale.iso"
touch "$TMP/marker"
sleep 1

# Old artifacts, empty files, symlinks, and nested files must not be selected.
: > "$OUT/empty.iso"
printf target > "$TMP/target.iso"
ln -s "$TMP/target.iso" "$OUT/link.iso"
printf nested > "$OUT/nested/nested.iso"
if bash "$ROOT/build/find_new_iso.sh" "$OUT" "$TMP/marker" >/dev/null 2>&1; then
  echo "FAIL: stale, empty, symlinked, or nested ISO was accepted." >&2
  exit 1
fi

printf fresh > "$OUT/fresh.iso"
selected="$(bash "$ROOT/build/find_new_iso.sh" "$OUT" "$TMP/marker")"
[[ "$selected" == "$OUT/fresh.iso" ]] || {
  echo "FAIL: wrong ISO selected: $selected" >&2
  exit 1
}

printf second > "$OUT/second.iso"
if bash "$ROOT/build/find_new_iso.sh" "$OUT" "$TMP/marker" >/dev/null 2>&1; then
  echo "FAIL: ambiguous multiple fresh ISOs were accepted." >&2
  exit 1
fi

if bash "$ROOT/build/find_new_iso.sh" "$OUT" "$TMP/missing-marker" >/dev/null 2>&1; then
  echo "FAIL: missing build marker was accepted." >&2
  exit 1
fi
if bash "$ROOT/build/find_new_iso.sh" "$TMP/missing-product" "$TMP/marker" >/dev/null 2>&1; then
  echo "FAIL: missing product directory was accepted." >&2
  exit 1
fi

echo "Fresh ISO artifact selection tests passed."
