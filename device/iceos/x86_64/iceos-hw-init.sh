#!/system/bin/sh
# Read-only generic x86_64 PC hardware inventory.
# Never reads serial numbers, MAC addresses, disk UUIDs, or user files.

SYS_ROOT="${ICEOS_SYS_ROOT:-/sys}"
PROC_ROOT="${ICEOS_PROC_ROOT:-/proc}"
OUT_DIR="${ICEOS_OUT_DIR:-/data/vendor/iceos/hardware}"
OUT_FILE="$OUT_DIR/summary.txt"

mkdir -p "$OUT_DIR" || exit 1
TMP_FILE="$OUT_FILE.tmp"
umask 027

{
    echo "IceOS hardware inventory"
    echo "schema=1"
    echo "kernel=$(uname -r 2>/dev/null)"
    echo "architecture=$(uname -m 2>/dev/null)"
    echo "firmware=$(if [ -d "$SYS_ROOT/firmware/efi" ]; then echo UEFI; else echo unknown-or-legacy; fi)"

    if [ -r "$SYS_ROOT/class/dmi/id/sys_vendor" ]; then
        echo "system_vendor=$(cat "$SYS_ROOT/class/dmi/id/sys_vendor" 2>/dev/null | tr '\n' ' ')"
    fi
    if [ -r "$SYS_ROOT/class/dmi/id/product_name" ]; then
        echo "system_model=$(cat "$SYS_ROOT/class/dmi/id/product_name" 2>/dev/null | tr '\n' ' ')"
    fi
    if [ -r "$PROC_ROOT/meminfo" ]; then
        awk '/^MemTotal:/ { print "memory_kib=" $2; exit }' "$PROC_ROOT/meminfo"
    fi

    echo "pci_devices_begin"
    for dev in "$SYS_ROOT"/bus/pci/devices/*; do
        [ -d "$dev" ] || continue
        vendor=$(cat "$dev/vendor" 2>/dev/null)
        device=$(cat "$dev/device" 2>/dev/null)
        class=$(cat "$dev/class" 2>/dev/null)
        [ -n "$vendor" ] && [ -n "$device" ] && [ -n "$class" ] || continue
        case "$class" in
            0x03*) kind=gpu ;;
            0x01*) kind=storage ;;
            0x02*) kind=network ;;
            0x04*) kind=multimedia ;;
            0x0c03*) kind=usb-controller ;;
            *) kind=other ;;
        esac
        echo "$kind vendor=$vendor device=$device class=$class"
    done
    echo "pci_devices_end"

    echo "input_devices_begin"
    for node in "$SYS_ROOT"/class/input/input*; do
        [ -d "$node" ] || continue
        name=$(cat "$node/name" 2>/dev/null | tr '\n' ' ')
        [ -n "$name" ] && echo "input=$name"
    done
    echo "input_devices_end"

    echo "usb_devices_begin"
    for node in "$SYS_ROOT"/bus/usb/devices/*; do
        [ -d "$node" ] || continue
        vendor=$(cat "$node/idVendor" 2>/dev/null)
        product=$(cat "$node/idProduct" 2>/dev/null)
        [ -n "$vendor" ] && [ -n "$product" ] && echo "usb vendor=$vendor product=$product"
    done
    echo "usb_devices_end"
} > "$TMP_FILE" || exit 1

chmod 0640 "$TMP_FILE"
mv -f "$TMP_FILE" "$OUT_FILE"
exit 0
