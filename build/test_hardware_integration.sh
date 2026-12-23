#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

sh -n "$ROOT/device/iceos/x86_64/iceos-hw-init.sh"
bash -n "$ROOT/build/verify_iceos_kernel_config.sh"
python3 -m json.tool "$ROOT/device/iceos/x86_64/hardware-policy.json" >/dev/null

SYS="$TMP/sys"
PROC="$TMP/proc"
OUT="$TMP/out"
mkdir -p "$SYS/firmware/efi" "$SYS/class/dmi/id" "$SYS/bus/pci/devices/0000:00:02.0" "$SYS/class/input/input0" "$SYS/bus/usb/devices/1-1" "$PROC"
printf 'IceOS Test Vendor\n' > "$SYS/class/dmi/id/sys_vendor"
printf 'Generic Test PC\n' > "$SYS/class/dmi/id/product_name"
printf '0x8086\n' > "$SYS/bus/pci/devices/0000:00:02.0/vendor"
printf '0x1234\n' > "$SYS/bus/pci/devices/0000:00:02.0/device"
printf '0x030000\n' > "$SYS/bus/pci/devices/0000:00:02.0/class"
printf 'Test Keyboard\n' > "$SYS/class/input/input0/name"
printf 'abcd\n' > "$SYS/bus/usb/devices/1-1/idVendor"
printf 'ef01\n' > "$SYS/bus/usb/devices/1-1/idProduct"
printf 'MemTotal:       8192000 kB\n' > "$PROC/meminfo"

ICEOS_SYS_ROOT="$SYS" ICEOS_PROC_ROOT="$PROC" ICEOS_OUT_DIR="$OUT" sh "$ROOT/device/iceos/x86_64/iceos-hw-init.sh"
REPORT="$OUT/summary.txt"
test -s "$REPORT"
grep -q '^architecture=' "$REPORT"
grep -q '^firmware=UEFI$' "$REPORT"
grep -q '^system_vendor=IceOS Test Vendor' "$REPORT"
grep -q '^memory_kib=8192000$' "$REPORT"
grep -q 'gpu vendor=0x8086 device=0x1234' "$REPORT"
grep -q 'input=Test Keyboard' "$REPORT"
grep -q 'usb vendor=abcd product=ef01' "$REPORT"
if grep -Eiq 'serial|mac_address|disk_uuid' "$REPORT"; then
  echo "Privacy-sensitive identifier leaked into inventory report." >&2
  exit 1
fi

CONFIG="$TMP/kernel.config"
symbols=(X86_64 PCI ACPI EFI DMI DRM INPUT INPUT_EVDEV HID USB USB_XHCI_HCD USB_STORAGE SCSI ATA SATA_AHCI BLK_DEV_NVME FW_LOADER)
: > "$CONFIG"
for symbol in "${symbols[@]}"; do printf 'CONFIG_%s=y\n' "$symbol" >> "$CONFIG"; done
printf 'CONFIG_CFG80211=m\nCONFIG_MAC80211=m\nCONFIG_BT=m\n' >> "$CONFIG"
bash "$ROOT/build/verify_iceos_kernel_config.sh" --config "$CONFIG" >/dev/null
sed -i '/^CONFIG_BLK_DEV_NVME=/d' "$CONFIG"
if bash "$ROOT/build/verify_iceos_kernel_config.sh" --config "$CONFIG" >/dev/null 2>&1; then
  echo "Kernel config checker accepted a missing required NVMe option." >&2
  exit 1
fi

echo "IceOS hardware integration tests passed."
