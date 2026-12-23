#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/bin" "$TMP/sys/firmware/efi" "$TMP/sys/class/dmi/id" "$TMP/sys/class/drm"
printf 'TestVendor\n' > "$TMP/sys/class/dmi/id/sys_vendor"
printf 'TestPC\n' > "$TMP/sys/class/dmi/id/product_name"
printf 'DO_NOT_REPORT_SERIAL\n' > "$TMP/sys/class/dmi/id/product_serial"
ln -s /dev/null "$TMP/sys/class/drm/card0"
cat > "$TMP/bin/lscpu" <<'EOF'
#!/usr/bin/env bash
printf 'Architecture: x86_64\nModel name: Test CPU\nCPU(s): 4\n'
EOF
cat > "$TMP/bin/free" <<'EOF'
#!/usr/bin/env bash
printf 'Mem: 8Gi 2Gi 6Gi\n'
EOF
cat > "$TMP/bin/lspci" <<'EOF'
#!/usr/bin/env bash
printf '00:02.0 VGA compatible controller [0300]: Test GPU [1234:5678]\n'
EOF
cat > "$TMP/bin/lsblk" <<'EOF'
#!/usr/bin/env bash
printf 'NAME MODEL SIZE TYPE TRAN\nnvme0n1 TestSSD 256G disk nvme\n'
EOF
cat > "$TMP/bin/lsusb" <<'EOF'
#!/usr/bin/env bash
printf 'Bus 001 Device 001: ID 1234:5678 Test USB\n'
EOF
cat > "$TMP/bin/ip" <<'EOF'
#!/usr/bin/env bash
printf 'lo UNKNOWN 00:11:22:33:44:55\net0 UP aa:bb:cc:dd:ee:ff\n'
EOF
chmod +x "$TMP/bin/"*
PATH="$TMP/bin:/usr/bin:/bin" bash "$ROOT/build/collect_pc_hardware.sh" --sys-root "$TMP/sys" --output "$TMP/report.txt" >/dev/null
grep -q 'Firmware mode: UEFI' "$TMP/report.txt"
grep -q 'TestVendor' "$TMP/report.txt"
grep -q 'TestPC' "$TMP/report.txt"
grep -q 'Test GPU' "$TMP/report.txt"
grep -q 'nvme0n1 TestSSD' "$TMP/report.txt"
grep -q 'card0' "$TMP/report.txt"
if grep -Eq 'DO_NOT_REPORT_SERIAL|00:11:22:33:44:55|aa:bb:cc:dd:ee:ff' "$TMP/report.txt"; then
  echo "Sensitive unique identifier leaked into inventory report." >&2
  exit 1
fi
echo "Generic PC hardware inventory test passed."
