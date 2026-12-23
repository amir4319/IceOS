#!/usr/bin/env bash
set -Eeuo pipefail

ISO=""
OUT_DIR="${ICEOS_QEMU_TEST_OUT:-}"
WAIT_SECONDS="${ICEOS_QEMU_BOOT_WAIT:-90}"
FIRMWARE="both"

usage() {
  cat <<'USAGE'
Usage: test_pc_iso_qemu.sh --iso PATH [--out-dir PATH] [--wait-seconds N] [--firmware bios|uefi|both]

Runs a bounded, headless QEMU boot smoke test. It verifies that the VM starts,
keeps running for the observation window, and records serial/debug evidence.
It is NOT proof that Android userspace reached the launcher; inspect evidence
and perform a manual visual/interactive boot test before release.
USAGE
}

while (($#)); do
  case "$1" in
    --iso) [[ $# -ge 2 ]] || { echo "ERROR: --iso needs a path" >&2; exit 2; }; ISO="$2"; shift 2 ;;
    --out-dir) [[ $# -ge 2 ]] || { echo "ERROR: --out-dir needs a path" >&2; exit 2; }; OUT_DIR="$2"; shift 2 ;;
    --wait-seconds) [[ $# -ge 2 ]] || { echo "ERROR: --wait-seconds needs a number" >&2; exit 2; }; WAIT_SECONDS="$2"; shift 2 ;;
    --firmware) [[ $# -ge 2 ]] || { echo "ERROR: --firmware needs bios, uefi, or both" >&2; exit 2; }; FIRMWARE="$2"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "ERROR: unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ -n "$ISO" && -s "$ISO" ]] || { echo "ERROR: a non-empty ISO is required." >&2; exit 2; }
[[ "$WAIT_SECONDS" =~ ^[1-9][0-9]*$ ]] || { echo "ERROR: wait seconds must be a positive integer." >&2; exit 2; }
[[ "$FIRMWARE" == bios || "$FIRMWARE" == uefi || "$FIRMWARE" == both ]] || { echo "ERROR: firmware must be bios, uefi, or both." >&2; exit 2; }
command -v qemu-system-x86_64 >/dev/null 2>&1 || { echo "ERROR: qemu-system-x86_64 is required." >&2; exit 3; }
command -v timeout >/dev/null 2>&1 || { echo "ERROR: GNU timeout is required." >&2; exit 3; }

if [[ -z "$OUT_DIR" ]]; then OUT_DIR="$(mktemp -d "${TMPDIR:-/tmp}/iceos-qemu-boot.XXXXXX")"; else mkdir -p "$OUT_DIR"; fi
OUT_DIR="$(cd "$OUT_DIR" && pwd)"
ISO="$(cd "$(dirname "$ISO")" && pwd)/$(basename "$ISO")"

find_ovmf() {
  local candidate
  for candidate in \
    /usr/share/OVMF/OVMF_CODE.fd \
    /usr/share/ovmf/OVMF.fd \
    /usr/share/edk2/x64/OVMF_CODE.4m.fd \
    /usr/share/edk2/ovmf/OVMF_CODE.fd; do
    if [[ -s "$candidate" ]]; then printf '%s\n' "$candidate"; return 0; fi
  done
  return 1
}

run_one() {
  local mode="$1" firmware_args=()
  local serial_log="$OUT_DIR/qemu-$mode-serial.log"
  local debug_log="$OUT_DIR/qemu-$mode-debug.log"
  local rc=0

  if [[ "$mode" == uefi ]]; then
    local ovmf
    ovmf="$(find_ovmf)" || { echo "ERROR: UEFI test requested but OVMF firmware was not found." >&2; return 4; }
    firmware_args=(-bios "$ovmf")
  fi

  echo "Starting QEMU $mode boot smoke test for $WAIT_SECONDS seconds."
  set +e
  timeout --signal=TERM --kill-after=10 "$WAIT_SECONDS" \
    qemu-system-x86_64 \
      -machine q35,accel=tcg \
      -cpu max \
      -m 4096 \
      -smp 2 \
      "${firmware_args[@]}" \
      -cdrom "$ISO" \
      -boot order=d,menu=on \
      -vga std \
      -display none \
      -serial "file:$serial_log" \
      -monitor none \
      -no-reboot \
      -no-shutdown \
      -d guest_errors \
      -D "$debug_log"
  rc=$?
  set -e

  if (( rc != 124 )); then
    echo "ERROR: QEMU $mode did not remain alive for the full observation window (exit=$rc)." >&2
    return 5
  fi

  printf 'firmware=%s\nwait_seconds=%s\nqemu_exit=timeout_expected\n' "$mode" "$WAIT_SECONDS" > "$OUT_DIR/qemu-$mode-result.txt"
  [[ -f "$serial_log" ]] || : > "$serial_log"
  [[ -f "$debug_log" ]] || : > "$debug_log"
  echo "[PASS] QEMU $mode VM remained running for $WAIT_SECONDS seconds."
  echo "Evidence: $serial_log ; $debug_log"
}

case "$FIRMWARE" in
  bios) run_one bios ;;
  uefi) run_one uefi ;;
  both) run_one bios && run_one uefi ;;
esac

cat > "$OUT_DIR/README.txt" <<'REPORT'
IceOS QEMU boot smoke-test evidence

The test starts the ISO in QEMU using software emulation and confirms that the
QEMU process remains alive for the configured observation window. Serial and
guest-error logs are retained for diagnosis.

A running VM alone does not prove that the bootloader, Android kernel, init,
SystemUI, or launcher completed startup. Review the logs and perform a visual
interactive boot test before treating the ISO as boot-verified.
REPORT

echo "QEMU boot smoke tests completed. Evidence directory: $OUT_DIR"
