#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/build/build_experimental_iso.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

if bash "$SCRIPT" --help >/dev/null; then :; else exit 1; fi
if bash "$SCRIPT" --base-iso "$TMP/missing.iso" --payload-dir "$TMP" >/dev/null 2>&1; then
  echo "ERROR: missing base ISO was accepted." >&2
  exit 1
fi
: > "$TMP/base.iso"
mkdir "$TMP/payload"
if bash "$SCRIPT" --base-iso "$TMP/base.iso" --payload-dir "$TMP/payload" >/dev/null 2>&1; then
  echo "ERROR: empty payload was accepted." >&2
  exit 1
fi
echo "Experimental ISO argument guards passed."
