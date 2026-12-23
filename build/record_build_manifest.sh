#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="${AOSP_WORKSPACE:-$HOME/iceos-aosp}"
OUT="${1:-$ROOT/out/target/product/x86_64_tablet}"
REPORT="${ICEOS_BUILD_REPORT:-$ROOT/iceos-build-report.txt}"

if [[ ! -d "$ROOT/.repo" ]]; then
  echo "ERROR: No initialized AOSP workspace at $ROOT" >&2
  exit 1
fi

mkdir -p "$(dirname "$REPORT")"
{
  echo "IceOS generic x86_64 PC Build Report"
  echo "Generated (UTC): $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "Workspace: $ROOT"
  echo "Product output: $OUT"
  echo
  echo "[Manifest]"
  (cd "$ROOT" && repo manifest -r) 2>&1 || echo "Manifest revision export unavailable."
  echo
  echo "[Build artifacts]"
  if [[ -d "$OUT" ]]; then
    find "$OUT" -maxdepth 1 -type f -printf '%f\t%s bytes\n' | sort
    echo
    echo "[SHA-256]"
    find "$OUT" -maxdepth 1 -type f -print0 | sort -z | xargs -0 -r sha256sum
  else
    echo "Product output directory not found."
  fi
  echo
  echo "LIMITATION: This report records build artifacts only; it does not certify PC hardware compatibility or live boot."
} > "$REPORT"

echo "Build report written to: $REPORT"
