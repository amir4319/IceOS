#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE="${AOSP_WORKSPACE:-$HOME/iceos-aosp}"
PROFILE="${ICEOS_BUILD_PROFILE:-standard}"
if [[ -n "${BUILD_JOBS:-}" ]]; then
  JOBS="$BUILD_JOBS"
elif [[ "$PROFILE" == "16gb" ]]; then
  JOBS=1
else
  JOBS="$(nproc)"
fi
INSTALLER_SOURCE="${AAROPA_SOURCE:-bliss}"

usage() {
  cat <<'USAGE'
Usage:
  ICEOS_BUILD_PROFILE=16gb bash build/build_pc_iso.sh [--workspace PATH] [--jobs N] [--installer-source bliss|bass]

Builds the IceOS x86_64 PC product and its bootable ISO using the pinned
BlissOS xylobium-x86 manifest and Ananda-Aropa bootable/aaropa integration.

Options:
  --workspace PATH          Synced source tree (default: ~/iceos-aosp)
  --jobs N                  Parallel build jobs (default: 1 for 16gb profile, otherwise nproc)
  --installer-source NAME   Ananda-Aropa installer flavor: bliss or bass (default: bliss)
  --help                    Show this help

Profiles:
  standard                  Conservative 64 GiB RAM host guard.
  16gb                      Best-effort: 12 GiB visible RAM + 24 GiB swap, one build job.
                            May still fail or be very slow on a 16 GB computer.

This is a full source build. The command does not partition or write to any attached disk.
USAGE
}

while (($#)); do
  case "$1" in
    --workspace)
      [[ $# -ge 2 ]] || { echo "ERROR: --workspace needs a path." >&2; exit 2; }
      WORKSPACE="$2"; shift 2 ;;
    --jobs)
      [[ $# -ge 2 ]] || { echo "ERROR: --jobs needs a number." >&2; exit 2; }
      JOBS="$2"; shift 2 ;;
    --installer-source)
      [[ $# -ge 2 ]] || { echo "ERROR: --installer-source needs bliss or bass." >&2; exit 2; }
      INSTALLER_SOURCE="$2"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "ERROR: unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ "$JOBS" =~ ^[1-9][0-9]*$ ]] || { echo "ERROR: --jobs must be a positive integer." >&2; exit 2; }
[[ "$INSTALLER_SOURCE" == "bliss" || "$INSTALLER_SOURCE" == "bass" ]] || {
  echo "ERROR: --installer-source must be bliss or bass." >&2
  exit 2
}
[[ "$(uname -s)" == "Linux" ]] || { echo "ERROR: Linux is required." >&2; exit 1; }
[[ -d "$WORKSPACE/.repo" && -f "$WORKSPACE/build/envsetup.sh" ]] || {
  echo "ERROR: no initialized AOSP/BlissOS source tree at $WORKSPACE." >&2
  echo "Initialize it with build/fetch_aosp.sh --sync on a capable Linux build host first." >&2
  exit 1
}
WORKSPACE="$(cd "$WORKSPACE" && pwd)"
AAROPA_DIR="$WORKSPACE/bootable/aaropa"
AAROPA_MK="$AAROPA_DIR/Android.mk"
PRODUCT_OUT="$WORKSPACE/out/target/product/x86_64_tablet"
FINAL_ISO="$PRODUCT_OUT/IceOS-x86_64.iso"

[[ -f "$AAROPA_DIR/download.sh" && -f "$AAROPA_MK" ]] || {
  echo "ERROR: Ananda-Aropa bootable/aaropa is missing from the synced manifest." >&2
  exit 1
}
if [[ -d "$WORKSPACE/bootable/newinstaller" ]]; then
  echo "ERROR: both bootable/newinstaller and bootable/aaropa are present." >&2
  echo "Resolve the upstream installer conflict in a disposable source workspace; no source was deleted." >&2
  exit 1
fi

bash "$SCRIPT_DIR/host_preflight.sh" --strict --profile "$PROFILE" --path "$WORKSPACE"
command -v xorriso >/dev/null 2>&1 || { echo "ERROR: xorriso is required for PC ISO creation." >&2; exit 1; }
command -v file >/dev/null 2>&1 || { echo "ERROR: file is required for ISO validation." >&2; exit 1; }

echo "Preparing Ananda-Aropa installer assets (source: $INSTALLER_SOURCE)."
AAROPA_SOURCE="$INSTALLER_SOURCE" bash "$AAROPA_DIR/download.sh"
for required in "$AAROPA_DIR/initrd_lib" "$AAROPA_DIR/iso/boot/grub/grub.cfg" "$AAROPA_DIR/boot_hybrid.img"; do
  [[ -e "$required" ]] || { echo "ERROR: Ananda-Aropa asset missing after preparation: $required" >&2; exit 1; }
done

bash "$SCRIPT_DIR/prepare_aaropa_branding.sh" "$AAROPA_MK"
bash "$SCRIPT_DIR/stage_apps_into_aosp.sh" --aosp-root "$WORKSPACE"
bash "$SCRIPT_DIR/integrate_systemui_startable.sh" --aosp-root "$WORKSPACE"
bash "$SCRIPT_DIR/integrate_launcher3_dock_client.sh" --aosp-root "$WORKSPACE"

echo "Building IceOS PC ISO (profile=$PROFILE, jobs=$JOBS, iceos_x86_64-userdebug, iso_img)."
mkdir -p "$PRODUCT_OUT"
BUILD_MARKER="$(mktemp "$WORKSPACE/.iceos-iso-build-start.XXXXXX")"
cleanup_build_marker() {
  [[ -z "${BUILD_MARKER:-}" ]] || rm -f -- "$BUILD_MARKER"
}
trap cleanup_build_marker EXIT

cd "$WORKSPACE"
source build/envsetup.sh
lunch iceos_x86_64-userdebug
m -j"$JOBS" iso_img

BUILT_ISO="$(bash "$SCRIPT_DIR/find_new_iso.sh" "$PRODUCT_OUT" "$BUILD_MARKER")"
BUILT_ISOS=("$BUILT_ISO")
rm -f -- "$BUILD_MARKER"
BUILD_MARKER=""
trap - EXIT

BUILT_ISO="${BUILT_ISOS[0]}"
if [[ "$BUILT_ISO" == "$FINAL_ISO" ]]; then
  bash "$SCRIPT_DIR/validate_pc_iso.sh" "$FINAL_ISO"
else
  bash "$SCRIPT_DIR/validate_pc_iso.sh" "$BUILT_ISO"
  ln -- "$BUILT_ISO" "$FINAL_ISO" || {
    echo "ERROR: refusing to replace an existing IceOS ISO: $FINAL_ISO" >&2
    exit 1
  }
  rm -- "$BUILT_ISO"
fi
sha256sum "$FINAL_ISO"
echo "IceOS PC ISO build and structural validation completed: $FINAL_ISO"
echo "A successful structural check is not a QEMU boot test or hardware compatibility certification."
