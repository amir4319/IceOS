#!/usr/bin/env bash
set -Eeuo pipefail

STRICT=0
PROFILE="${ICEOS_BUILD_PROFILE:-standard}"
CHECK_PATH="."
while (($#)); do
  case "$1" in
    --strict) STRICT=1; shift ;;
    --profile)
      [[ $# -ge 2 ]] || { echo "ERROR: --profile needs standard or 16gb." >&2; exit 2; }
      PROFILE="$2"; shift 2 ;;
    --path)
      [[ $# -ge 2 ]] || { echo "ERROR: --path needs a directory." >&2; exit 2; }
      CHECK_PATH="$2"; shift 2 ;;
    --help|-h)
      echo "Usage: host_preflight.sh [--strict] [--profile standard|16gb] [--path DIRECTORY]"
      echo "standard: 64 GiB RAM planning guard; 16gb: 12 GiB RAM plus 24 GiB swap, one build job."
      exit 0 ;;
    *) echo "ERROR: Unknown option: $1" >&2; exit 2 ;;
  esac
done

case "$PROFILE" in
  standard)
    MIN_MEM_KB=$((64 * 1024 * 1024))
    MIN_SWAP_KB=0
    PROFILE_DESCRIPTION="standard 64 GiB RAM baseline"
    ;;
  16gb)
    # Allow a nominal 16 GB machine whose firmware/reserved memory leaves
    # slightly less than 16 GiB visible to Linux. Large swap is mandatory.
    MIN_MEM_KB=$((12 * 1024 * 1024))
    MIN_SWAP_KB=$((24 * 1024 * 1024))
    PROFILE_DESCRIPTION="constrained 16 GB profile (12 GiB visible RAM + 24 GiB swap)"
    ;;
  *)
    echo "ERROR: Unknown build profile '$PROFILE' (expected standard or 16gb)." >&2
    exit 2
    ;;
esac

echo "=== IceOS Build Host Preflight ==="
echo "Build profile: $PROFILE ($PROFILE_DESCRIPTION)"
[[ "$(uname -s)" == "Linux" ]] || { echo "ERROR: Linux host required."; exit 1; }

ARCH="$(uname -m)"
echo
echo "Architecture: $ARCH"
echo "CPU threads: $(nproc)"
echo
echo "Memory and swap:"
free -h
echo
echo "Disk:"
while [[ ! -e "$CHECK_PATH" && "$CHECK_PATH" != "/" ]]; do CHECK_PATH="$(dirname "$CHECK_PATH")"; done
df -h "$CHECK_PATH"

MEM_KB="$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)"
SWAP_KB="$(awk '/^SwapTotal:/ {print $2}' /proc/meminfo)"
DISK_KB="$(df -Pk "$CHECK_PATH" | awk 'NR==2 {print $4}')"
[[ "$MEM_KB" =~ ^[0-9]+$ && "$SWAP_KB" =~ ^[0-9]+$ && "$DISK_KB" =~ ^[0-9]+$ ]] || {
  echo "ERROR: Could not determine available build resources." >&2
  exit 1
}

MIN_DISK_KB=$((500 * 1024 * 1024))
READY=1

echo
if [[ "$ARCH" != "x86_64" ]]; then
  echo "[BLOCKER] PC build host must be 64-bit x86_64."
  READY=0
fi
if (( MEM_KB < MIN_MEM_KB )); then
  echo "[BLOCKER] Physical RAM is below the $PROFILE_DESCRIPTION."
  READY=0
else
  echo "[OK] Physical RAM meets the $PROFILE profile threshold."
fi
if (( SWAP_KB < MIN_SWAP_KB )); then
  echo "[BLOCKER] Swap is below the required $((MIN_SWAP_KB / 1024 / 1024)) GiB for the $PROFILE profile."
  READY=0
elif (( MIN_SWAP_KB > 0 )); then
  echo "[OK] Swap meets the constrained-build threshold."
fi
if (( DISK_KB < MIN_DISK_KB )); then
  echo "[BLOCKER] Free disk space is below the 500 GiB PC source-tree planning guard."
  READY=0
else
  echo "[OK] Free disk space meets the 500 GiB PC source-tree planning guard."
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
    echo "ERROR: refusing PC source sync/build because this host does not meet the selected profile." >&2
    exit 3
  fi
  echo "WARNING: This host is not suitable for the selected PC source sync/build profile."
fi

if [[ "$PROFILE" == "16gb" ]]; then
  echo "CAUTION: The 16gb profile is best-effort. Swap can prevent some memory-pressure failures but cannot guarantee a successful AOSP build; builds may be very slow or still run out of memory."
fi
