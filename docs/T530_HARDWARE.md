# ThinkPad T530 hardware validation

Run the inventory script from a Linux live USB or installed Linux system:

```bash
chmod +x build/collect_t530_hardware.sh
./build/collect_t530_hardware.sh
```

It creates `iceos-hardware-report.txt` in the current directory.

## Current validation status

- Target device: Lenovo ThinkPad T530.
- CPU architecture: expected x86_64; must be confirmed by the report.
- Graphics: Intel HD Graphics 4000 is common on T530 configurations, but the exact PCI ID and working kernel driver must be confirmed.
- Wi-Fi, Ethernet, audio, webcam, trackpad, hotkeys and suspend: configuration-dependent and not yet validated.
- UEFI and legacy boot: both must be tested without modifying the internal disk.
- No disk formatting, partition changes, bootloader installation or Windows modification is part of this inventory step.

Do not publish the generated report publicly without reviewing it for serial numbers, MAC addresses and other device identifiers.
