#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="${AOSP_WORKSPACE:-$HOME/iceos-aosp}"
PROFILE="${ICEOS_BUILD_PROFILE:-standard}"
if [[ -n "${BUILD_JOBS:-}" ]]; then
  JOBS="$BUILD_JOBS"
elif [[ "$PROFILE" == "16gb" ]]; then
  JOBS=1
else
  JOBS="$(nproc)"
fi
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

if ! [[ "$JOBS" =~ ^[1-9][0-9]*$ ]]; then
  echo "ERROR: BUILD_JOBS must be a positive integer." >&2
  exit 2
fi

if [[ "$(uname -s)" != "Linux" ]]; then
  echo "ERROR: Linux is required to build IceOS PC images." >&2
  exit 1
fi

if [[ ! -d "$ROOT/build/make" || ! -f "$ROOT/build/envsetup.sh" ]]; then
  echo "ERROR: generic PC source tree not found at $ROOT" >&2
  echo "Run build/fetch_aosp.sh --sync on a capable Linux build host first." >&2
  exit 1
fi

ROOT="$(cd "$ROOT" && pwd)"
bash "$SCRIPT_DIR/host_preflight.sh" --strict --profile "$PROFILE" --path "$ROOT"
PRODUCT_OUT="$ROOT/out/target/product/x86_64_tablet"

# Stage product apps, then wire both SystemUI's CoreStartable and Launcher3
# Quickstep's taskbar client into the actual checked-out Android source tree.
bash "$SCRIPT_DIR/stage_apps_into_aosp.sh" --aosp-root "$ROOT"
bash "$SCRIPT_DIR/integrate_systemui_startable.sh" --aosp-root "$ROOT"
bash "$SCRIPT_DIR/integrate_launcher3_dock_client.sh" --aosp-root "$ROOT"

cd "$ROOT"
source build/envsetup.sh
lunch iceos_x86_64-userdebug
echo "Building with profile=$PROFILE and jobs=$JOBS."
m -j"$JOBS"

echo
echo "IceOS generic x86_64 PC build command completed."
echo "Expected output: $PRODUCT_OUT"
echo "PC boot, kernel, Mesa and device integration are inherited from the BlissOS/Android-x86 generic PC tree. Live-image and installer validation remain separate milestones."

if [[ -f "$SCRIPT_DIR/validate_aosp_output.sh" ]]; then
  bash "$SCRIPT_DIR/validate_aosp_output.sh" "$PRODUCT_OUT"
else
  echo "WARNING: Output validator not found beside this script; validate the product output separately."
fi
