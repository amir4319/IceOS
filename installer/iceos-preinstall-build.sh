#!/usr/bin/env bash
set -Eeuo pipefail

# IceOS pre-install self-builder.
# Run from a temporary Linux live environment or an existing Linux workstation.
# It builds the ISO before installation and NEVER writes to an attached disk.

REPO_URL="${ICEOS_GIT_URL:-https://github.com/amir4319/IceOS.git}"
SOURCE_REF="${ICEOS_SOURCE_REF:-main}"
BUILD_ROOT="${ICEOS_BUILD_ROOT:-$HOME/iceos-preinstall-build}"
AOSP_WORKSPACE="${ICEOS_AOSP_WORKSPACE:-$BUILD_ROOT/aosp}"
OUTPUT_DIR="${ICEOS_OUTPUT_DIR:-$BUILD_ROOT/artifacts}"
PROFILE="${ICEOS_BUILD_PROFILE:-16gb}"
JOBS=""
RUN_QEMU=1

usage() {
  cat <<'USAGE'
IceOS pre-install self-builder

Usage:
  bash installer/iceos-preinstall-build.sh [options]

Options:
  --profile standard|16gb   Build host profile (default: 16gb best-effort)
  --jobs N                  Build parallelism (default: 1 for 16gb, nproc for standard)
  --workspace PATH          Root directory for source and build files
  --output PATH             Directory for the completed ISO and checksum
  --skip-qemu               Skip QEMU smoke tests (ISO structural checks still run)
  --help                    Show this help

This script must run in Linux x86_64 before installing IceOS.
It downloads the IceOS source and pinned BlissOS PC source, compiles AOSP/Soong
and the Zenith kernel through the product build, then creates and validates ISO.
It does not install Linux, repartition disks, format drives, or install IceOS.
The user must manually boot the generated ISO and choose an installation target.
USAGE
}

while (($#)); do
  case "$1" in
    --profile) [[ $# -ge 2 ]] || { echo "ERROR: --profile needs a value." >&2; exit 2; }; PROFILE="$2"; shift 2 ;;
    --jobs) [[ $# -ge 2 ]] || { echo "ERROR: --jobs needs a value." >&2; exit 2; }; JOBS="$2"; shift 2 ;;
    --workspace) [[ $# -ge 2 ]] || { echo "ERROR: --workspace needs a path." >&2; exit 2; }; BUILD_ROOT="$2"; AOSP_WORKSPACE="$BUILD_ROOT/aosp"; OUTPUT_DIR="$BUILD_ROOT/artifacts"; shift 2 ;;
    --output) [[ $# -ge 2 ]] || { echo "ERROR: --output needs a path." >&2; exit 2; }; OUTPUT_DIR="$2"; shift 2 ;;
    --skip-qemu) RUN_QEMU=0; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "ERROR: unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ "$PROFILE" == standard || "$PROFILE" == 16gb ]] || { echo "ERROR: profile must be standard or 16gb." >&2; exit 2; }
if [[ -z "$JOBS" ]]; then
  if [[ "$PROFILE" == 16gb ]]; then JOBS=1; else JOBS="$(nproc)"; fi
fi
[[ "$JOBS" =~ ^[1-9][0-9]*$ ]] || { echo "ERROR: jobs must be a positive integer." >&2; exit 2; }
[[ "$(uname -s)" == Linux && "$(uname -m)" == x86_64 ]] || {
  echo "ERROR: IceOS full self-build requires a Linux x86_64 environment. A Windows shell or Android phone is not sufficient." >&2
  exit 1
}

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
KIT_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
mkdir -p "$BUILD_ROOT" "$OUTPUT_DIR"
BUILD_ROOT="$(cd "$BUILD_ROOT" && pwd)"
OUTPUT_DIR="$(cd "$OUTPUT_DIR" && pwd)"
AOSP_WORKSPACE="$BUILD_ROOT/aosp"

echo "=== IceOS pre-install self-build ==="
echo "IceOS source ref: $SOURCE_REF"
echo "Build profile: $PROFILE"
echo "Build jobs: $JOBS"
echo "Build workspace: $BUILD_ROOT"
echo "ISO output: $OUTPUT_DIR"
echo
echo "Step 1/6: checking build-host capacity before downloading large sources."
bash "$KIT_ROOT/build/host_preflight.sh" --strict --profile "$PROFILE" --path "$BUILD_ROOT"
for tool in git repo curl python3 make gcc g++ xorriso file; do
  command -v "$tool" >/dev/null 2>&1 || { echo "ERROR: required tool missing: $tool" >&2; exit 3; }
done
if (( RUN_QEMU )); then
  command -v qemu-system-x86_64 >/dev/null 2>&1 || { echo "ERROR: QEMU is required unless --skip-qemu is selected." >&2; exit 3; }
fi

echo
echo "Step 2/6: preparing an isolated IceOS source checkout."
ICEOS_SOURCE="$BUILD_ROOT/IceOS"
if [[ -e "$ICEOS_SOURCE" ]]; then
  echo "ERROR: source checkout already exists: $ICEOS_SOURCE" >&2
  echo "Choose a fresh --workspace path; this script will not overwrite an existing checkout." >&2
  exit 4
fi
if [[ "$KIT_ROOT" == "$ICEOS_SOURCE" ]]; then
  echo "ERROR: build workspace must not be the current IceOS source checkout." >&2
  exit 4
fi
git clone --depth 1 --branch "$SOURCE_REF" "$REPO_URL" "$ICEOS_SOURCE"
test -x "$ICEOS_SOURCE/build/host_preflight.sh" || { echo "ERROR: cloned IceOS checkout is missing executable build tooling." >&2; exit 4; }

echo
echo "Step 3/6: synchronizing the pinned BlissOS generic-PC Android source."
export AOSP_WORKSPACE
export ICEOS_BUILD_PROFILE="$PROFILE"
if [[ "$PROFILE" == 16gb ]]; then export SYNC_JOBS="${SYNC_JOBS:-2}"; else export SYNC_JOBS="${SYNC_JOBS:-4}"; fi
bash "$ICEOS_SOURCE/build/fetch_aosp.sh" --sync --profile "$PROFILE"

echo
echo "Step 4/6: compiling IceOS product, Android platform, and selected PC kernel; creating ISO."
if [[ -z "${BUILD_JOBS:-}" ]]; then export BUILD_JOBS="$JOBS"; fi
bash "$ICEOS_SOURCE/build/build_pc_iso.sh" --workspace "$AOSP_WORKSPACE" --jobs "$JOBS"

# Verify every first-party app was registered in the product package list.
APP_MAKEFILE="$AOSP_WORKSPACE/vendor/iceos/products/iceos_apps.mk"
test -s "$APP_MAKEFILE" || { echo "ERROR: IceOS app product makefile was not staged." >&2; exit 5; }
for app in IceHome IceExplorer IceSettings IceDock IceControlCenter IceNotes IcePDF IceWindow; do
  grep -Fq "    $app" "$APP_MAKEFILE" || {
    echo "ERROR: IceOS app module missing from product package list: $app" >&2; exit 5;
  }
done

ISO="$AOSP_WORKSPACE/out/target/product/x86_64_tablet/IceOS-x86_64.iso"
test -s "$ISO"
echo
echo "Step 5/6: validating ISO structure and recording checksum."
bash "$ICEOS_SOURCE/build/validate_pc_iso.sh" "$ISO"
sha256sum "$ISO" | tee "$OUTPUT_DIR/IceOS-x86_64.iso.sha256"
cp --no-clobber "$ISO" "$OUTPUT_DIR/IceOS-x86_64.iso"
file "$OUTPUT_DIR/IceOS-x86_64.iso" | tee "$OUTPUT_DIR/IceOS-x86_64.iso.file.txt"

if (( RUN_QEMU )); then
  echo
  echo "Step 6/6: running bounded BIOS and UEFI QEMU smoke tests."
  bash "$ICEOS_SOURCE/build/test_pc_iso_qemu.sh" --iso "$OUTPUT_DIR/IceOS-x86_64.iso" --firmware both --wait-seconds 90 --out-dir "$OUTPUT_DIR/qemu-evidence"
else
  echo
  echo "Step 6/6: QEMU smoke tests skipped by request; ISO structure was still checked."
fi

cat > "$OUTPUT_DIR/BUILD-RESULT.txt" <<REPORT
IceOS pre-install self-build result
source_ref=$SOURCE_REF
app_modules=IceHome,IceExplorer,IceSettings,IceDock,IceControlCenter,IceNotes,IcePDF,IceWindow
profile=$PROFILE
jobs=$JOBS
iso=$OUTPUT_DIR/IceOS-x86_64.iso
sha256_file=$OUTPUT_DIR/IceOS-x86_64.iso.sha256
qemu_tests=$([[ "$RUN_QEMU" == 1 ]] && echo requested || echo skipped)
installation=NOT_PERFORMED
REPORT

echo
echo "SUCCESS: IceOS ISO has been built before installation."
echo "ISO: $OUTPUT_DIR/IceOS-x86_64.iso"
echo "Checksum: $OUTPUT_DIR/IceOS-x86_64.iso.sha256"
echo "No disk was partitioned, formatted, or modified by this script."
echo "Next: verify the checksum, boot the ISO from USB, and manually select the installation target."
