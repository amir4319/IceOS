#!/usr/bin/env bash
# Collect a shareable, non-unique hardware inventory for IceOS PC compatibility.
set -Eeuo pipefail

OUT="iceos-pc-hardware-report.txt"
SYS_ROOT="/sys"
while (($#)); do
  case "$1" in
    --output)
      [[ $# -ge 2 ]] || { echo "ERROR: --output needs a file path." >&2; exit 2; }
      OUT="$2"; shift 2 ;;
    --sys-root)
      [[ $# -ge 2 ]] || { echo "ERROR: --sys-root needs a directory." >&2; exit 2; }
      SYS_ROOT="$2"; shift 2 ;;
    --help|-h)
      echo "Usage: collect_pc_hardware.sh [--output FILE] [--sys-root DIRECTORY]"
      echo "Creates a hardware report without serial numbers, MAC addresses, disk UUIDs, or mount paths."
      exit 0 ;;
    *) echo "ERROR: Unknown option: $1" >&2; exit 2 ;;
  esac
done

{
  echo "IceOS generic x86_64 PC hardware inventory"
  echo "Generated: $(date -Is)"
  echo "Review this report before sharing."
  echo
  echo "== Architecture and kernel =="
  uname -m
  uname -sr
  echo
  echo "== CPU model and features =="
  if command -v lscpu >/dev/null 2>&1; then
    lscpu 2>/dev/null | grep -E '^(Architecture|Vendor ID|Model name|CPU family|Model:|Stepping:|CPU\(s\)|Thread\(s\) per core|Core\(s\) per socket|Socket\(s\)|Flags):' || true
  else
    grep -m1 -E '^(vendor_id|model name|cpu family|model|flags)[[:space:]]*:' /proc/cpuinfo 2>/dev/null || true
  fi
  echo
  echo "== Memory =="
  if command -v free >/dev/null 2>&1; then free -h; else grep -E 'MemTotal|MemAvailable' /proc/meminfo; fi
  echo
  echo "== Firmware and system model (no serial fields) =="
  if [[ -d "$SYS_ROOT/firmware/efi" ]]; then echo "Firmware mode: UEFI"; else echo "Firmware mode: Legacy BIOS or unknown"; fi
  for f in sys_vendor product_name product_version bios_vendor bios_version; do
    p="$SYS_ROOT/class/dmi/id/$f"
    if [[ -r "$p" ]]; then printf '%s: %s\n' "$f" "$(tr -d '\000\r\n' < "$p")"; fi
  done
  echo
  echo "== PCI devices (GPU, storage, network, audio, chipset) =="
  if command -v lspci >/dev/null 2>&1; then lspci -nnk; else echo "lspci not installed"; fi
  echo
  echo "== Storage device summary (no serials, UUIDs, or mount paths) =="
  if command -v lsblk >/dev/null 2>&1; then
    lsblk -o NAME,MODEL,SIZE,TYPE,TRAN 2>/dev/null || true
  else
    echo "lsblk not installed"
  fi
  echo
  echo "== USB device vendor/product IDs =="
  if command -v lsusb >/dev/null 2>&1; then lsusb; else echo "lsusb not installed"; fi
  echo
  echo "== Graphics device nodes =="
  if [[ -d "$SYS_ROOT/class/drm" ]]; then
    find "$SYS_ROOT/class/drm" -mindepth 1 -maxdepth 1 -type l -printf '%f\n' 2>/dev/null | sort
  else
    echo "DRM sysfs entries unavailable"
  fi
  echo
  echo "== Network interface names and state (no hardware addresses) =="
  if command -v ip >/dev/null 2>&1; then ip -brief link 2>/dev/null | awk '{print $1, $2}'; else echo "ip command not installed"; fi
} | tee "$OUT"

echo
echo "Report saved to: $OUT"
echo "The report intentionally omits serial numbers, MAC addresses, disk UUIDs, and mount paths."
