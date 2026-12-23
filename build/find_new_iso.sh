#!/usr/bin/env bash
set -Eeuo pipefail

if [[ "$#" -ne 2 ]]; then
  echo "Usage: find_new_iso.sh PRODUCT_OUTPUT_DIR BUILD_MARKER" >&2
  exit 2
fi
PRODUCT_DIR="$1"
BUILD_MARKER="$2"

[[ -d "$PRODUCT_DIR" ]] || { echo "ERROR: product output directory does not exist: $PRODUCT_DIR" >&2; exit 1; }
[[ -f "$BUILD_MARKER" ]] || { echo "ERROR: build marker does not exist: $BUILD_MARKER" >&2; exit 1; }

mapfile -t ISOS < <(find "$PRODUCT_DIR" -maxdepth 1 -type f -name '*.iso' -size +0c -newer "$BUILD_MARKER" -print | sort)
if [[ "${#ISOS[@]}" -ne 1 ]]; then
  printf 'ERROR: expected exactly one non-empty ISO newer than this build marker, found %s.\n' "${#ISOS[@]}" >&2
  printf '%s\n' "${ISOS[@]}" >&2
  exit 1
fi
printf '%s\n' "${ISOS[0]}"
