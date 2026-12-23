#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/build/prepare_iso_payload.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

bash "$SCRIPT" --help >/dev/null
if bash "$SCRIPT" >/dev/null 2>&1; then
  echo "ERROR: missing arguments were accepted." >&2
  exit 1
fi
mkdir "$TMP/apks"
if bash "$SCRIPT" --apk-dir "$TMP/missing" --output-dir "$TMP/out" >/dev/null 2>&1; then
  echo "ERROR: missing APK directory was accepted." >&2
  exit 1
fi
if bash "$SCRIPT" --apk-dir "$TMP/apks" --output-dir "$TMP/out" >/dev/null 2>&1; then
  echo "ERROR: empty APK directory was accepted." >&2
  exit 1
fi
echo "ISO APK payload argument guards passed."
