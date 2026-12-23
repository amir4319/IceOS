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
if [[ -n "${SYNC_JOBS:-}" ]]; then
  :
elif [[ "$PROFILE" == "16gb" ]]; then
  SYNC_JOBS=2
else
  SYNC_JOBS=4
fi
DO_SYNC=0

usage() {
  cat <<'USAGE'
Usage:
  ICEOS_BUILD_PROFILE=16gb bash build/iceos.sh [--sync] [--workspace PATH] [--jobs N]

Options:
  --sync             Synchronize the generic PC source tree before building (large download).
  --workspace PATH   AOSP workspace (default: ~/iceos-aosp).
  --jobs N           Parallel build jobs (default: 1 for 16gb profile, otherwise nproc).
  --help             Show this help.

Profiles:
  standard           Conservative 64 GiB RAM host guard.
  16gb               Best-effort constrained profile: 14 GiB visible RAM, 24 GiB swap,
                     and one parallel build job. It may still fail or be very slow.

The pipeline stages IceOS apps/product, builds iceos_x86_64-userdebug,
validates system.img, and records a build manifest. This is a PC OS image,
not an Android recovery ZIP or an in-place Android app update.
USAGE
}

while (($#)); do
  case "$1" in
    --sync) DO_SYNC=1; shift ;;
    --workspace)
      [[ $# -ge 2 ]] || { echo "Missing path after --workspace" >&2; exit 2; }
      WORKSPACE="$2"; shift 2 ;;
    --jobs)
      [[ $# -ge 2 ]] || { echo "Missing value after --jobs" >&2; exit 2; }
      JOBS="$2"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ "$JOBS" =~ ^[1-9][0-9]*$ ]] || {
  echo "ERROR: jobs must be a positive integer." >&2
  exit 2
}

if [[ "$(uname -s)" != "Linux" ]]; then
  echo "ERROR: Linux is required for AOSP builds." >&2
  exit 1
fi

bash "$SCRIPT_DIR/host_preflight.sh" --strict --profile "$PROFILE" --path "$WORKSPACE"

if (( DO_SYNC )); then
  command -v repo >/dev/null 2>&1 || {
    echo "ERROR: Google repo tool is required for --sync." >&2
    exit 1
  }
  AOSP_WORKSPACE="$WORKSPACE" SYNC_JOBS="${SYNC_JOBS:-2}" ICEOS_BUILD_PROFILE="$PROFILE" \
    bash "$SCRIPT_DIR/fetch_aosp.sh" --sync
elif [[ ! -f "$WORKSPACE/build/envsetup.sh" ]]; then
  echo "ERROR: No initialized generic PC source tree at $WORKSPACE." >&2
  echo "Run with --sync on a capable Linux host to download the generic PC build tree." >&2
  exit 1
fi

WORKSPACE="$(cd "$WORKSPACE" && pwd)"

AOSP_WORKSPACE="$WORKSPACE" BUILD_JOBS="$JOBS" ICEOS_BUILD_PROFILE="$PROFILE" \
  bash "$SCRIPT_DIR/build_aosp_x86_64.sh"

AOSP_WORKSPACE="$WORKSPACE" \
  bash "$SCRIPT_DIR/record_build_manifest.sh" \
  "$WORKSPACE/out/target/product/x86_64_tablet"

echo
echo "IceOS generic x86_64 PC build pipeline completed."
echo "A successful build does not by itself prove bootability on all PCs; test the generated PC image on real hardware before creating an installer."
