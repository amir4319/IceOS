#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
OUT="$TMP/product"
mkdir -p "$OUT"
printf old > "$OUT/stale.iso"
touch "$TMP/marker"
sleep 1

if bash "$ROOT/build/find_new_iso.sh" "$OUT" "$TMP/marker" >/dev/null 2>&1; then
  echo "FAIL: stale ISO was accepted as output from the current build." >&2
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

echo "Fresh ISO artifact selection tests passed."
