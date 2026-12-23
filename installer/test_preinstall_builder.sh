#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
BUILDER="$ROOT/installer/iceos-preinstall-build.sh"
BUILD="$ROOT/build/build_pc_iso.sh"
PRODUCT="$ROOT/device/iceos/x86_64/iceos_x86_64.mk"
bash -n "$BUILDER"
bash -n "$BUILD"
bash "$BUILDER" --help >/dev/null
grep -q 'SOURCE_REF="${ICEOS_SOURCE_REF:-main}"' "$BUILDER"
grep -q 'stage_apps_into_aosp.sh' "$BUILD"
grep -q 'vendor/iceos/products/iceos_apps.mk' "$PRODUCT"
for app in IceHome IceExplorer IceSettings IceDock IceControlCenter IceNotes IcePDF IceWindow; do
  grep -q "$app" "$BUILDER"
done
grep -q 'iso_img' "$BUILD"
grep -q 'validate_pc_iso.sh' "$BUILD"
echo "IceOS pre-install builder contract passed."
