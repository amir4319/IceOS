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

## Compatibility tiers (planning targets, not certified minimums)

| Tier | RAM target | Intended configuration |
|---|---:|---|
| Lite | 4 GB | Reduced background services, conservative animations, fallback graphics path where supported |
| Standard | 8 GB | Normal desktop experience and common multitasking |
| Performance | 16 GB+ | Higher multitasking limits and richer desktop effects |

The tier is selected from available resources at runtime; it must not change the supported CPU architecture or silently disable essential security, networking, storage, or accessibility features. Four gigabytes is a compatibility goal to investigate, not a promise that current Android 17/BlissOS builds will run acceptably.

## Candidate baseline (not a certified minimum)

- 64-bit Intel or AMD CPU with x86_64-v2 instruction support; the upstream generic PC board currently targets Sandy Bridge-class CPU features. Older 64-bit processors may not boot.
- UEFI firmware and a GPT-formatted USB drive for initial live testing.
- At least 8 GB RAM and 32 GB free storage are practical initial test targets for running the OS; these are project planning values, not verified minimums. Build-host requirements are much higher and are checked separately.
- Intel and AMD graphics are first-class upstream Mesa targets; discrete GPU support still depends on model and driver.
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

The repository now selects the BlissOS `xylobium-x86` PC manifest and layers `iceos_x86_64` on `device/generic/x86_64_tablet`. The upstream tree includes an x86 PC kernel source, firmware, Mesa/DRM components, and generic audio/input/network integration. The board configuration lists Intel and AMD Mesa drivers plus Nouveau, but this is not a guarantee that every GPU or peripheral works.

IceOS has not yet completed a full build against this tree, produced a bootable live ISO, or passed physical-PC boot tests. The selected upstream manifest is an actively moving development branch; exact project revisions must be recorded with `repo manifest -r` for each build. App APK compilation alone does not satisfy the PC compatibility milestone.

## Safe installation policy

- Start with a live USB that does not write to internal disks.
- Collect compatibility data before offering installation.
- Default to preserving existing partitions and operating systems.
- Require explicit confirmation for every destructive disk operation.
- Provide a recovery/rollback path before any installer is considered production-ready.


## Source-tree verification command

After syncing the BlissOS PC source tree, verify that its generic x86_64 board configuration contains the expected CPU ABI, kernel hook, Mesa GPU drivers, ALSA audio, and nl80211 wireless settings before staging IceOS:

```bash
bash build/verify_pc_source.sh --aosp-root /path/to/pc-source
```

The staging command runs this check automatically. It also confirms that the product-selected `kernel/x86/zenith/Makefile` is present, because the upstream generic product enables its Zenith kernel configuration. It validates source configuration only; it does not compile Android or certify any physical computer.

## Hardware inventory command

On a Linux live system, run:

```bash
bash build/collect_pc_hardware.sh --output iceos-pc-hardware-report.txt
```

The report captures CPU architecture/features, RAM, firmware mode, system model, PCI/graphics/storage/network/audio controllers, USB IDs, and display nodes. It deliberately omits serial numbers, MAC addresses, disk UUIDs, and mount paths. Review the report before sharing; machine model and device inventory can still be identifying in combination.


## Windows 11 hardware inventory

For users who develop or test from Windows 11, run the read-only PowerShell
inventory script from the repository root:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\\build\\collect_pc_hardware_windows.ps1
```

It records CPU model/core counts, RAM, graphics adapter/driver, disk model/
capacity, firmware mode, and Secure Boot status. It deliberately omits serial
numbers, MAC addresses, disk identifiers, and volume identifiers. Review the
generated report before sharing it. This script inventories hardware only;
it does not build AOSP, install drivers, modify disks, or certify compatibility.

The Windows host can be used for source editing, Java/app work, documentation,
and lightweight validation. The current Android/BlissOS full-tree build path
still requires a supported Linux build environment or remote build host; a
Windows inventory script does not remove that requirement.


## Hardware matrix validation

Validate the hardware test plan and, optionally, a recorded per-PC result file before sharing it:

```powershell
python .\build\validate_pc_hardware_matrix.py --self-test
python .\build\validate_pc_hardware_matrix.py --result .\pc-hardware-results.json
```

A result file must contain a status for every check in the matrix. Use `not_applicable` only when a component or feature is genuinely absent; unresolved checks must remain `not_tested`. The validator checks structure and completeness, not whether a device actually passed a physical test.
