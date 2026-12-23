# IceOS

IceOS is an AOSP-based desktop operating-system project targeting **mainstream x86_64 PCs** with Intel or AMD processors.

## Hardware target

- Architecture: x86_64 (64-bit Intel and AMD PCs)
- Intended firmware: UEFI first; Legacy BIOS only where the selected boot chain supports it
- Intended device classes: desktops, mini PCs, laptops, and supported virtual machines
- Graphics, Wi-Fi, Bluetooth, audio, touch, sleep, and peripheral support depend on the exact hardware and available Linux/AOSP drivers
- HarmonyOS-inspired IceOS interface with desktop and tablet-oriented layouts

The project is no longer tied to the Lenovo ThinkPad T530. No individual PC model is claimed as fully supported until it passes the hardware compatibility tests described in [PC compatibility](docs/PC_COMPATIBILITY.md).

## Architecture

- AOSP-based Android platform
- x86_64 PC-first direction
- Keyboard, mouse, and touch-oriented desktop experience
- Optional root configuration
- Windows-preserving installation is a requirement for a future installer; no partition is to be formatted without explicit user confirmation

## Build infrastructure

- GitHub Actions for lightweight application CI
- Privacy-conscious hardware inventory: `bash build/collect_pc_hardware.sh`
- Registered `iceos_x86_64-userdebug` product currently inherits AOSP's generic x86_64 emulator configuration. It is a development target, **not yet a general bare-metal PC image**.
- AOSP manifest baseline: `android17-release` (overridable with `AOSP_BRANCH`)
- One-command pipeline: `bash build/iceos.sh` (add `--sync` only on a capable Linux build host)
- Full AOSP source compilation and a bootable PC ISO have not yet been completed.

## Project status

The repository contains build-preparation scripts, a generic x86_64 development product, CI checks, and Java prototypes for IceHome, IceExplorer, IceSettings, IceDock, IceControlCenter, IceNotes, IcePDF, and IceWindow. The eight applications have compiled into debug APKs, but that does not establish hardware compatibility or a complete operating system.

No bootable general-PC ISO, PC kernel/driver bundle, production installer, or verified hardware compatibility list exists yet.

## Safety

- Preserve existing operating systems and user data.
- Never format or repartition a disk without explicit confirmation.
- No anti-cheat bypasses.

## Taskbar platform design

See [Launcher3 Taskbar Integration](docs/LAUNCHER3_TASKBAR_INTEGRATION.md) for the Android 17 taskbar architecture and implementation plan. The earlier SystemUI taskbar experiment is not the product integration path. Persistent system-taskbar customization is not yet complete.

## Next milestones

1. Define and build a generic x86_64 PC boot/kernel platform rather than a model-specific device tree.
2. Add UEFI boot and a safe live-USB test image.
3. Validate graphics, storage, USB, keyboard, touchpad, audio, Ethernet, Wi-Fi, Bluetooth, suspend/resume, and external displays across multiple PC families.
4. Create a hardware compatibility list from actual test reports.
5. Build a non-destructive installer only after live-boot and hardware tests pass.
