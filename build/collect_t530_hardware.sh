#!/usr/bin/env bash
# Backward-compatible entry point; the inventory is now hardware-agnostic.
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
exec bash "$SCRIPT_DIR/collect_pc_hardware.sh" "$@"
