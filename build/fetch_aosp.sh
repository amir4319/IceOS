#!/usr/bin/env bash
set -Eeuo pipefail

AOSP_URL="https://android.googlesource.com/platform/manifest"
AOSP_BRANCH="${AOSP_BRANCH:-android-latest-release}"
WORKSPACE="${AOSP_WORKSPACE:-$HOME/iceos-aosp}"

if [[ "$(uname -s)" != "Linux" ]]; then
    echo "ERROR: Linux is required."
    exit 1
fi

if ! command -v repo >/dev/null 2>&1; then
    echo "ERROR: Google repo tool is not installed."
    exit 1
fi

mkdir -p "$WORKSPACE"
cd "$WORKSPACE"

if [[ ! -d .repo ]]; then
    repo init \
      --partial-clone \
      -b "$AOSP_BRANCH" \
      -u "$AOSP_URL"
else
    echo "AOSP repository already initialized."
fi

echo "AOSP workspace: $WORKSPACE"
echo "Initialization completed."

read -r -p "Start downloading AOSP sources? (yes/no): " answer

if [[ "$answer" == "yes" ]]; then
    repo sync -c -j8
else
    echo "Source download postponed."
fi
