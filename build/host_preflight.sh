#!/usr/bin/env bash
set -Eeuo pipefail

echo "=== IceOS Build Host Preflight ==="

if [[ "$(uname -s)" != "Linux" ]]; then
    echo "ERROR: Linux host required."
    exit 1
fi

echo
echo "CPU:"
nproc

echo
echo "Memory:"
free -h

echo
echo "Disk:"
df -h .

echo
echo "Required tools:"
for tool in git curl python3 make gcc g++; do
    if command -v "$tool" >/dev/null 2>&1; then
        echo "[OK] $tool"
    else
        echo "[MISSING] $tool"
    fi
done

echo
echo "Preflight report completed."
echo "This script does not download or modify AOSP sources."
