#!/usr/bin/env bash
set -Eeuo pipefail

AOSP_URL="https://android.googlesource.com/platform/manifest"
AOSP_BRANCH="${AOSP_BRANCH:-android17-release}"
WORKSPACE="${AOSP_WORKSPACE:-$HOME/iceos-aosp}"
SYNC_MODE="ask"

usage() {
  cat <<'USAGE'
Usage: fetch_aosp.sh [--sync|--no-sync] [--help]

  --sync       Initialize (if needed) and sync AOSP sources without prompting.
  --no-sync    Initialize (if needed), but do not download source projects.
  --help       Show this help.

Environment:
  AOSP_BRANCH    Manifest branch (default: android17-release)
  AOSP_WORKSPACE Workspace path (default: ~/iceos-aosp)
  SYNC_JOBS      Parallel sync jobs (default: 4)
USAGE
}

while (($#)); do
  case "$1" in
    --sync) SYNC_MODE="yes" ;;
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
if ! command -v repo >/dev/null 2>&1; then
  echo "ERROR: Google repo tool is not installed." >&2
  exit 1
fi
if ! command -v git >/dev/null 2>&1; then
  echo "ERROR: git is required." >&2
  exit 1
fi

SYNC_JOBS="${SYNC_JOBS:-4}"
if ! [[ "$SYNC_JOBS" =~ ^[1-9][0-9]*$ ]]; then
  echo "ERROR: SYNC_JOBS must be a positive integer." >&2
  exit 2
fi

if [[ "$SYNC_MODE" == "yes" ]]; then
  SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
  bash "$SCRIPT_DIR/host_preflight.sh" --strict --path "$WORKSPACE"
fi

mkdir -p "$WORKSPACE"
cd "$WORKSPACE"

if [[ ! -d .repo ]]; then
  repo init --partial-clone -b "$AOSP_BRANCH" -u "$AOSP_URL"
else
  echo "Existing AOSP checkout detected; keeping its manifest configuration."
fi

echo "AOSP workspace: $WORKSPACE"
echo "Manifest branch: $AOSP_BRANCH"

if [[ "$SYNC_MODE" == "ask" ]]; then
  if [[ -t 0 ]]; then
    read -r -p "Download/synchronize the large AOSP source tree now? (yes/no): " answer
    [[ "$answer" == "yes" ]] && SYNC_MODE="yes" || SYNC_MODE="no"
  else
    echo "Non-interactive session: source sync skipped. Use --sync to start it."
    SYNC_MODE="no"
  fi
fi

if [[ "$SYNC_MODE" == "yes" ]]; then
  echo "Starting AOSP sync with $SYNC_JOBS jobs. This may require substantial disk space and bandwidth."
  repo sync -c -j"$SYNC_JOBS"
  echo "AOSP source synchronization completed."
else
  echo "Source synchronization skipped."
fi
