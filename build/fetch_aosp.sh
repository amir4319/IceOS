#!/usr/bin/env bash
set -Eeuo pipefail

AOSP_URL="${AOSP_MANIFEST_URL:-https://github.com/BlissOS/platform_manifest.git}"
AOSP_BRANCH="${AOSP_BRANCH:-xylobium-x86}"
WORKSPACE="${AOSP_WORKSPACE:-$HOME/iceos-aosp}"
SYNC_MODE="ask"
PROFILE="${ICEOS_BUILD_PROFILE:-standard}"

usage() {
  cat <<'USAGE'
Usage: fetch_aosp.sh [--sync|--no-sync] [--profile standard|16gb] [--help]

Initializes the IceOS PC build tree from the BlissOS/Android-x86 PC manifest.
This remains an AOSP-based build, with the PC boot, kernel, Mesa and hardware
integration supplied by the upstream generic x86_64 PC device tree.

Options:
  --sync       Initialize (if needed) and sync the large PC source tree.
  --no-sync    Initialize (if needed), but do not download source projects.
  --profile    Host resource guard profile (standard or best-effort 16gb).
  --help       Show this help.

Environment:
  AOSP_MANIFEST_URL  Manifest URL (default: BlissOS/platform_manifest)
  AOSP_BRANCH        Manifest branch (default: xylobium-x86)
  AOSP_WORKSPACE     Workspace path (default: ~/iceos-aosp)
  SYNC_JOBS          Parallel sync jobs (default: 2 for 16gb, otherwise 4)
USAGE
}

while (($#)); do
  case "$1" in
    --sync) SYNC_MODE="yes" ;;
    --profile)
      [[ $# -ge 2 ]] || { echo "ERROR: --profile needs standard or 16gb." >&2; exit 2; }
      PROFILE="$2"; shift 2; continue ;;
    --no-sync) SYNC_MODE="no" ;;
    --help|-h) usage; exit 0 ;;
    *) echo "ERROR: Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

if [[ "$(uname -s)" != "Linux" ]]; then
  echo "ERROR: Linux is required." >&2
  exit 1
fi
command -v repo >/dev/null 2>&1 || { echo "ERROR: Google repo tool is not installed." >&2; exit 1; }
command -v git >/dev/null 2>&1 || { echo "ERROR: git is required." >&2; exit 1; }

if [[ -n "${SYNC_JOBS:-}" ]]; then
  :
elif [[ "$PROFILE" == "16gb" ]]; then
  SYNC_JOBS=2
else
  SYNC_JOBS=4
fi
[[ "$SYNC_JOBS" =~ ^[1-9][0-9]*$ ]] || { echo "ERROR: SYNC_JOBS must be a positive integer." >&2; exit 2; }

mkdir -p "$WORKSPACE"
cd "$WORKSPACE"

if [[ ! -d .repo ]]; then
  repo init --partial-clone --git-lfs -b "$AOSP_BRANCH" -u "$AOSP_URL"
else
  MANIFEST_REMOTE="$(git -C .repo/manifests remote get-url origin 2>/dev/null || true)"
  if [[ "$MANIFEST_REMOTE" != "$AOSP_URL" ]]; then
    echo "ERROR: Existing repo checkout uses a different manifest: $MANIFEST_REMOTE" >&2
    echo "Use a new empty AOSP_WORKSPACE for the generic PC source tree; existing files were not changed." >&2
    exit 4
  fi

  # repo init pins the manifest checkout to the selected branch. Do not silently
  # sync an existing workspace from a different branch just because its URL matches.
  MANIFEST_BRANCH="$(git -C .repo/manifests branch --show-current 2>/dev/null || true)"
  if [[ -z "$MANIFEST_BRANCH" ]]; then
    echo "ERROR: Cannot determine the checked-out manifest branch in $WORKSPACE/.repo/manifests." >&2
    echo "Use a fresh AOSP_WORKSPACE or restore the manifest checkout to a named branch; no sync was started." >&2
    exit 5
  fi
  if [[ "$MANIFEST_BRANCH" != "$AOSP_BRANCH" ]]; then
    echo "ERROR: Existing workspace manifest branch is '$MANIFEST_BRANCH', requested '$AOSP_BRANCH'." >&2
    echo "Use a fresh AOSP_WORKSPACE or explicitly initialize the intended manifest branch; no sync was started." >&2
    exit 5
  fi
  echo "Existing IceOS PC source checkout detected on manifest branch $MANIFEST_BRANCH; keeping its manifest configuration."
fi

echo "PC manifest: $AOSP_URL"
echo "Manifest branch: $AOSP_BRANCH"
echo "Workspace: $WORKSPACE"

if [[ "$SYNC_MODE" == "ask" ]]; then
  if [[ -t 0 ]]; then
    read -r -p "Synchronize the large generic PC source tree now? (yes/no): " answer
    [[ "$answer" == "yes" ]] && SYNC_MODE="yes" || SYNC_MODE="no"
  else
    echo "Non-interactive session: source sync skipped. Use --sync to start it."
    SYNC_MODE="no"
  fi
fi

if [[ "$SYNC_MODE" == "yes" ]]; then
  SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
  bash "$SCRIPT_DIR/host_preflight.sh" --strict --profile "$PROFILE" --path "$WORKSPACE"
  echo "Starting PC source sync with $SYNC_JOBS jobs. This needs substantial disk space and bandwidth."
  repo sync -c --force-sync --no-tags --no-clone-bundle -j"$SYNC_JOBS" --optimized-fetch --prune
  echo "Generic PC source synchronization completed."
else
  echo "Source synchronization skipped."
fi
