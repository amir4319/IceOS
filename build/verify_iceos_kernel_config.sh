#!/usr/bin/env bash
set -Eeuo pipefail

CONFIG=""
while (($#)); do
  case "$1" in
    --config)
      [[ $# -ge 2 ]] || { echo "ERROR: --config needs a kernel .config path." >&2; exit 2; }
      CONFIG="$2"; shift 2 ;;
    --help|-h)
      echo "Usage: verify_iceos_kernel_config.sh --config PATH_TO_KERNEL_DOT_CONFIG"
      exit 0 ;;
    *) echo "ERROR: unknown option: $1" >&2; exit 2 ;;
  esac
done

[[ -n "$CONFIG" && -f "$CONFIG" ]] || { echo "ERROR: provide an existing kernel .config." >&2; exit 2; }

required=(X86_64 PCI ACPI EFI DMI DRM INPUT INPUT_EVDEV HID USB USB_XHCI_HCD USB_STORAGE SCSI ATA SATA_AHCI BLK_DEV_NVME FW_LOADER)
optional=(CFG80211 MAC80211 WLAN BT SOUND SND_HDA_INTEL)
failed=0

check_symbol() {
  local symbol="$1" requiredness="$2"
  if grep -Eq "^CONFIG_${symbol}=(y|m)$" "$CONFIG"; then
    echo "[OK] CONFIG_${symbol}"
  elif grep -Eq "^# CONFIG_${symbol} is not set$" "$CONFIG"; then
    if [[ "$requiredness" == required ]]; then
      echo "[MISSING] CONFIG_${symbol}"; failed=1
    else
      echo "[OPTIONAL-MISSING] CONFIG_${symbol}"
    fi
  else
    if [[ "$requiredness" == required ]]; then
      echo "[MISSING] CONFIG_${symbol}"; failed=1
    else
      echo "[OPTIONAL-UNKNOWN] CONFIG_${symbol}"
    fi
  fi
}

for symbol in "${required[@]}"; do check_symbol "$symbol" required; done
for symbol in "${optional[@]}"; do check_symbol "$symbol" optional; done

if (( failed )); then
  echo "ERROR: kernel config is missing one or more IceOS PC baseline options." >&2
  exit 1
fi

echo "Kernel configuration meets the IceOS baseline. Optional device drivers still depend on upstream modules, firmware, and the actual hardware."
