#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  bash build/stage_apps_into_aosp.sh --aosp-root PATH

Copies IceOS Android app modules, the Soong namespace, the Launcher3-side dock-state
client scaffold, and the IceOS product overlay into an initialized BlissOS/Android-x86
generic PC source tree.
It generates vendor/iceos/products/iceos_apps.mk, which the IceOS product
configuration includes.

This does not modify upstream product files, add a bare-metal PC boot chain or drivers, compile
AOSP, or alter disk partitions.
USAGE
}

AOSP_ROOT=""
PC_DEVICE=""
while (($#)); do
  case "$1" in
    --aosp-root)
      [[ $# -ge 2 ]] || { echo "Missing path after --aosp-root" >&2; exit 2; }
      AOSP_ROOT="$2"
      shift 2
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

[[ -n "$AOSP_ROOT" ]] || { echo "--aosp-root is required" >&2; exit 2; }
command -v realpath >/dev/null 2>&1 || { echo "ERROR: realpath is required." >&2; exit 1; }
AOSP_ROOT="$(realpath -e -- "$AOSP_ROOT")"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PC_DEVICE="$AOSP_ROOT/device/generic/x86_64_tablet"
[[ -f "$AOSP_ROOT/build/envsetup.sh" ]] || {
  echo "Not an initialized source tree: $AOSP_ROOT" >&2
  exit 1
}

[[ -f "$PC_DEVICE/bliss_x86_64_tablet.mk" && -f "$PC_DEVICE/BoardConfig.mk" ]] || {
  echo "ERROR: Generic PC device tree not found. Initialize the BlissOS xylobium-x86 manifest; emulator-only AOSP trees are not supported." >&2
  exit 1
}

bash "$SCRIPT_DIR/verify_pc_source.sh" --aosp-root "$AOSP_ROOT"
SOURCE_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
DEST_ROOT="$AOSP_ROOT/vendor/iceos"
DEST_APPS="$DEST_ROOT/apps"
DEST_PRODUCTS="$DEST_ROOT/products"
DEST_LAUNCHER3="$DEST_ROOT/platform/launcher3"
DEST_DEVICE="$AOSP_ROOT/device/iceos/x86_64"
STAGING_MARKER="$DEST_ROOT/.iceos-managed-staging"
DEVICE_STAGING_MARKER="$DEST_DEVICE/.iceos-managed-staging"

# Ownership markers are security boundaries; never follow a marker symlink.
for marker in "$STAGING_MARKER" "$DEVICE_STAGING_MARKER"; do
  if [[ -L "$marker" ]]; then
    echo "Refusing symlinked IceOS staging ownership marker: $marker" >&2
    exit 1
  fi
done

APPS=(IceHome IceExplorer IceSettings IceDock IceControlCenter IceNotes IcePDF IceWindow IceUpdater)
[[ -f "$SOURCE_ROOT/apps/Android.bp" ]] || {
  echo "Missing Soong namespace declaration: apps/Android.bp" >&2
  exit 1
}
for app in "${APPS[@]}"; do
  [[ -f "$SOURCE_ROOT/apps/$app/Android.bp" ]] || {
    echo "Missing Android.bp for $app" >&2
    exit 1
  }
done

for required in AndroidProducts.mk device.mk iceos_x86_64.mk; do
  [[ -f "$SOURCE_ROOT/device/iceos/x86_64/$required" ]] || {
    echo "Missing IceOS x86_64 product file: $required" >&2
    exit 1
  }
done

# Never merge generated files into an unrelated vendor/iceos tree. Once this
# helper owns the destination, reruns replace each managed app directory so
# deleted source files cannot linger in subsequent builds.
if [[ -e "$DEST_ROOT" && ! -f "$STAGING_MARKER" ]]; then
  echo "Refusing to modify an existing, unmanaged destination: $DEST_ROOT" >&2
  exit 1
fi
if [[ -e "$DEST_DEVICE" && ! -f "$DEVICE_STAGING_MARKER" ]]; then
  echo "Refusing to modify an existing, unmanaged device destination: $DEST_DEVICE" >&2
  exit 1
fi
for path in "$AOSP_ROOT/vendor" "$AOSP_ROOT/device" "$AOSP_ROOT/device/iceos" "$DEST_ROOT" "$DEST_APPS" "$DEST_PRODUCTS" "$DEST_LAUNCHER3" "$DEST_DEVICE"; do
  if [[ -L "$path" ]]; then
    echo "Refusing symlinked IceOS staging destination: $path" >&2
    exit 1
  fi
done

# Reject nested links too: later cleanup/copy operations must never operate
# through a link hidden below an otherwise trusted, marker-owned directory.
for tree in "$DEST_ROOT" "$DEST_DEVICE"; do
  if [[ -d "$tree" ]] && find "$tree" -type l -print -quit | grep -q .; then
    echo "Refusing nested symlink in managed IceOS destination: $tree" >&2
    exit 1
  fi
done

# Source trees are inputs as well. Keep cp -R from carrying external links
# into the Android build tree.
for tree in "$SOURCE_ROOT/apps" "$SOURCE_ROOT/device/iceos/x86_64" "$SOURCE_ROOT/platform/launcher3"; do
  if [[ -d "$tree" ]] && find "$tree" -type l -print -quit | grep -q .; then
    echo "Refusing symlink in IceOS source tree: $tree" >&2
    exit 1
  fi
done
if [[ -e "$DEST_LAUNCHER3/IceDockRepository.java" && ! -f "$STAGING_MARKER" ]]; then
  echo "Refusing to overwrite an unmanaged Launcher3 bridge source." >&2
  exit 1
fi

mkdir -p "$DEST_APPS" "$DEST_PRODUCTS" "$DEST_LAUNCHER3" "$DEST_DEVICE"
printf '%s\n' "Managed by build/stage_apps_into_aosp.sh" > "$STAGING_MARKER"
printf '%s\n' "Managed by build/stage_apps_into_aosp.sh" > "$DEVICE_STAGING_MARKER"
cp "$SOURCE_ROOT/apps/Android.bp" "$DEST_APPS/Android.bp"
for app in "${APPS[@]}"; do
  rm -rf "$DEST_APPS/$app"
  mkdir -p "$DEST_APPS/$app"
  cp -R "$SOURCE_ROOT/apps/$app/." "$DEST_APPS/$app/"
  echo "Staged $app"
done

# These destinations are guarded by their ownership markers above. Remove stale
# managed files before copying so deleted source files cannot survive a rerun.
find "$DEST_DEVICE" -mindepth 1 -maxdepth 1 ! -name ".iceos-managed-staging" -exec rm -rf -- {} +
find "$DEST_LAUNCHER3" -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +
cp -R "$SOURCE_ROOT/device/iceos/x86_64/." "$DEST_DEVICE/"
for launcher_source in "$SOURCE_ROOT"/platform/launcher3/*.java; do
  [[ -f "$launcher_source" ]] || continue
  cp "$launcher_source" "$DEST_LAUNCHER3/"
done
echo "Staged all Launcher3-side IceDock integration sources"
echo "Staged IceOS x86_64 development product"

cat > "$DEST_PRODUCTS/iceos_apps.mk" <<'MAKE'
# Generated by IceOS build/stage_apps_into_aosp.sh.
# Include this file from the actual IceOS device/product makefile.
PRODUCT_SOONG_NAMESPACES += vendor/iceos/apps
PRODUCT_PACKAGES += \
    IceHome \
    IceExplorer \
    IceSettings \
    IceDock \
    IceControlCenter \
    IceNotes \
    IcePDF \
    IceWindow \
    IceUpdater
MAKE

echo
echo "IceOS app modules staged under vendor/iceos/apps."
echo "Registered PC build target: iceos_x86_64-userdebug"
echo "IceOS is layered on the upstream generic x86_64 PC board configuration; live-image and hardware validation remain required."
