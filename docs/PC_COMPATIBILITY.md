# Generic x86_64 PC compatibility strategy

## Target scope

The active hardware target is mainstream 64-bit PCs using Intel or AMD x86_64 processors. IceOS is not tied to a laptop model or a single motherboard. Desktops, laptops, mini PCs, and virtual machines are candidate platforms, not automatically supported devices.

## Compatibility layers

A successful boot is only the first test. Hardware support is tracked by layer:

1. **Firmware and boot:** UEFI boot, GPT disks, Secure Boot policy, boot menu behavior, and recovery path. Legacy BIOS is a later compatibility goal, not a promise.
2. **CPU and platform:** x86_64 CPU features, ACPI tables, timers, interrupt controllers, and chipset behavior.
3. **Storage:** SATA/AHCI, NVMe, USB storage, and supported filesystems. Installation must never overwrite another OS without explicit consent.
4. **Graphics:** Intel and AMD integrated graphics first, then selected discrete GPUs. A fallback display mode is required when accelerated graphics are unavailable. NVIDIA support must be evaluated separately by generation and driver availability.
5. **Input and USB:** USB keyboards/mice, touchpads, touchscreens, hubs, and common HID devices.
6. **Networking:** wired Ethernet first, then Wi-Fi and Bluetooth by chipset/driver.
7. **Audio and power:** common HDA/USB audio, suspend/resume, battery reporting, thermal controls, and external displays.

## Candidate baseline (not a certified minimum)

- 64-bit Intel or AMD processor capable of running the selected Android/AOSP x86_64 kernel.
- UEFI firmware and a GPT-formatted USB drive for initial live testing.
- At least 8 GB RAM and 32 GB free storage are practical initial test targets; these are project planning values, not verified platform minimums.
- Integrated Intel/AMD graphics are the first compatibility focus.
- Internet access is optional for booting but needed for online services and updates.

## Test matrix

Each tested PC should record only non-sensitive hardware information: manufacturer/model, CPU family, GPU PCI vendor/device ID, storage controller type, Ethernet/Wi-Fi chipset, audio codec, firmware mode, and test results. Remove serial numbers, MAC addresses, disk UUIDs, and other unique identifiers before sharing logs.

| Area | Required test |
|---|---|
| Boot | UEFI USB boot, cold boot, reboot, recovery |
| Display | Native resolution, brightness where supported, external display |
| Storage | Detect internal NVMe/SATA and removable USB storage |
| Input | Keyboard, touchpad, mouse, touchscreen if present |
| Network | Ethernet and Wi-Fi; Bluetooth separately |
| Audio | Speakers, headphone output, microphone |
| Power | Idle stability, thermal behavior, suspend/resume, battery |
| Installer | Dry-run partition detection; no writes during compatibility testing |

A model is listed as **tested** only after these checks are recorded. Partial results must be labeled by component; do not infer Wi-Fi or suspend support from a successful boot.

## Current implementation boundary

The repository's `iceos_x86_64-userdebug` target still inherits AOSP's generic x86_64 emulator product. It is not a bare-metal PC distribution and does not provide the bootloader, PC kernel configuration, complete driver set, live ISO, or installer needed for broad physical-PC support.

The next engineering stage is to select and validate a redistributable x86_64 PC boot/kernel base, add IceOS platform integration, and test live boot on multiple Intel and AMD machines. AOSP app APK compilation alone does not satisfy this milestone.

## Safe installation policy

- Start with a live USB that does not write to internal disks.
- Collect compatibility data before offering installation.
- Default to preserving existing partitions and operating systems.
- Require explicit confirmation for every destructive disk operation.
- Provide a recovery/rollback path before any installer is considered production-ready.


## Hardware inventory command

On a Linux live system, run:

```bash
bash build/collect_pc_hardware.sh --output iceos-pc-hardware-report.txt
```

The report captures CPU architecture/features, RAM, firmware mode, system model, PCI/graphics/storage/network/audio controllers, USB IDs, and display nodes. It deliberately omits serial numbers, MAC addresses, disk UUIDs, and mount paths. Review the report before sharing; machine model and device inventory can still be identifying in combination.
