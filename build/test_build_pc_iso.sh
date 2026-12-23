#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/build/build_pc_iso.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

bash "$SCRIPT" --help >/dev/null
grep -Fq 'mktemp "$WORKSPACE/.iceos-iso-build-start.XXXXXX"' "$SCRIPT" || {
  echo "FAIL: ISO build marker must live outside the cleanable product output directory." >&2
  exit 1
}
grep -Fq 'find_new_iso.sh' "$SCRIPT" || {
  echo "FAIL: PC ISO pipeline does not use the fresh-artifact selector." >&2
  exit 1
}
if bash "$SCRIPT" --jobs 0 >/dev/null 2>&1; then
  echo "FAIL: zero build jobs were accepted." >&2
  exit 1
fi
if bash "$SCRIPT" --installer-source unknown >/dev/null 2>&1; then
  echo "FAIL: unknown installer flavor was accepted." >&2
  exit 1
fi
if AOSP_WORKSPACE="$TMP/not-a-source-tree" bash "$SCRIPT" --workspace "$TMP/not-a-source-tree" >/dev/null 2>&1; then
  echo "FAIL: missing source tree was accepted." >&2
  exit 1
fi
echo "PC ISO build-pipeline argument and preflight tests passed."
