#!/usr/bin/env bash
set -Eeuo pipefail

OUT="${1:-iceos-hardware-report.txt}"
{
  echo "IceOS generic PC hardware inventory"
  echo "Generated: $(date -Is)"
  echo
  echo "== System =="
  uname -a
  echo
  echo "== CPU =="
  lscpu 2>/dev/null || grep -m1 -E 'model name|Hardware' /proc/cpuinfo || true
  echo
  echo "== Memory =="
  free -h 2>/dev/null || grep -E 'MemTotal|MemAvailable' /proc/meminfo
  echo
  echo "== Firmware / DMI =="
  for f in sys_vendor product_name product_version bios_vendor bios_version; do
    p="/sys/class/dmi/id/$f"
    [[ -r "$p" ]] && printf '%s: %s\n' "$f" "$(cat "$p")"
  done
  echo
  echo "== PCI devices (GPU, Wi-Fi, audio, chipset) =="
  if command -v lspci >/dev/null 2>&1; then
    lspci -nn
  else
    echo "lspci not installed"
  fi
  echo
  echo "== Block devices =="
  lsblk -o NAME,MODEL,SIZE,TYPE,FSTYPE,MOUNTPOINTS 2>/dev/null || true
  echo
  echo "== Graphics =="
  if command -v glxinfo >/dev/null 2>&1; then glxinfo -B 2>&1; else echo "glxinfo not installed"; fi
  echo
  echo "== Network interfaces =="
  ip -brief link 2>/dev/null || true
  echo
  echo "== USB devices =="
  lsusb 2>/dev/null || echo "lsusb not installed"
} | tee "$OUT"

echo
echo "Report saved to: $OUT"
echo "This report is for generic x86_64 compatibility assessment; remove unique identifiers before sharing."
echo "Review the report before sharing; it may contain device identifiers."
