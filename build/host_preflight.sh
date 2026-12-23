#!/usr/bin/env bash
set -Eeuo pipefail

STRICT=0
CHECK_PATH="."
while (($#)); do
  case "$1" in
    --strict) STRICT=1; shift ;;
    --path)
      [[ $# -ge 2 ]] || { echo "ERROR: --path needs a directory." >&2; exit 2; }
      CHECK_PATH="$2"; shift 2 ;;
    --help|-h)
      echo "Usage: host_preflight.sh [--strict] [--path DIRECTORY]"
      echo "--strict fails when the host is below generic PC source-tree build resources."
      exit 0 ;;
    *) echo "ERROR: Unknown option: $1" >&2; exit 2 ;;
  esac
done

echo "=== IceOS Build Host Preflight ==="
[[ "$(uname -s)" == "Linux" ]] || { echo "ERROR: Linux host required."; exit 1; }

ARCH="$(uname -m)"
echo
echo "Architecture: $ARCH"
echo "CPU threads: $(nproc)"
echo
echo "Memory:"
free -h
echo
echo "Disk:"
while [[ ! -e "$CHECK_PATH" && "$CHECK_PATH" != "/" ]]; do CHECK_PATH="$(dirname "$CHECK_PATH")"; done
df -h "$CHECK_PATH"

MEM_KB="$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)"
DISK_KB="$(df -Pk "$CHECK_PATH" | awk 'NR==2 {print $4}')"
[[ "$MEM_KB" =~ ^[0-9]+$ && "$DISK_KB" =~ ^[0-9]+$ ]] || {
  echo "ERROR: Could not determine available build resources." >&2
  exit 1
}

# BlissOS PC source-tree planning guard: 64 GB RAM and 500 GB free disk.
MIN_MEM_KB=$((64 * 1024 * 1024))
MIN_DISK_KB=$((500 * 1024 * 1024))
READY=1

echo
if [[ "$ARCH" != "x86_64" ]]; then
  echo "[BLOCKER] PC build host must be 64-bit x86_64."
  READY=0
fi
if (( MEM_KB < MIN_MEM_KB )); then
  echo "[BLOCKER] RAM is below the PC source build baseline of 64 GB."
  READY=0
else
  echo "[OK] RAM meets the 64 GB PC source build baseline."
fi
if (( DISK_KB < MIN_DISK_KB )); then
  echo "[BLOCKER] Free disk space is below the PC source-tree planning guard of 500 GB."
  READY=0
else
  echo "[OK] Free disk space meets the 500 GB PC source-tree planning guard."
fi

echo
echo "Required tools:"
for tool in git curl python3 make gcc g++ repo git-lfs rustup rustc cargo cargo-ndk bindgen cbindgen; do
  if command -v "$tool" >/dev/null 2>&1; then
    echo "[OK] $tool"
  else
    echo "[MISSING] $tool"
    READY=0
  fi
done

# The current BlissOS xylobium-x86 build documentation requires Rust via rustup,
# cargo-ndk, bindgen, cbindgen, and Android std targets for Mesa/kernel builds.
if command -v rustup >/dev/null 2>&1; then
  echo
  echo "Rust toolchain:"
  rustup show active-toolchain || true
  if command -v rustc >/dev/null 2>&1; then rustc --version; fi
  if command -v cargo >/dev/null 2>&1; then cargo --version; fi
  INSTALLED_RUST_TARGETS="$(rustup target list --installed 2>/dev/null || true)"
  for target in x86_64-linux-android i686-linux-android; do
    if grep -Fxq "$target" <<<"$INSTALLED_RUST_TARGETS"; then
      echo "[OK] Rust target $target"
    else
      echo "[MISSING] Rust target $target"
      READY=0
    fi
  done
else
  echo "[BLOCKER] rustup is required for the current BlissOS PC Mesa/kernel toolchain."
  READY=0
fi

echo
echo "Preflight report completed; no source files were changed."
if (( ! READY )); then
  if (( STRICT )); then
    echo "ERROR: refusing PC source sync/build because this host is below the PC source-tree planning guard." >&2
    exit 3
  fi
  echo "WARNING: This host is not suitable for a full AOSP sync/build."
fi
