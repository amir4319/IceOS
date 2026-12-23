#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/build/inspect_base_iso.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

bash "$SCRIPT" --help >/dev/null
if bash "$SCRIPT" >/dev/null 2>&1; then
  echo "ERROR: missing --iso was accepted." >&2
  exit 1
fi
if bash "$SCRIPT" --iso "$TMP/missing.iso" >/dev/null 2>&1; then
  echo "ERROR: missing ISO was accepted." >&2
  exit 1
fi
: > "$TMP/empty.iso"
if bash "$SCRIPT" --iso "$TMP/empty.iso" >/dev/null 2>&1; then
  echo "ERROR: empty ISO was accepted." >&2
  exit 1
fi
echo "Base ISO inspector argument guards passed."
