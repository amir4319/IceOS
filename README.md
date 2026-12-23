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
- The `iceos_x86_64-userdebug` product now layers IceOS on the BlissOS/Android-x86 generic x86_64 PC device tree, including PC kernel, Mesa/DRM and device integration. It is not yet a tested ISO or certified for all PCs.
- PC build manifest: `BlissOS/platform_manifest` branch `xylobium-x86` (overridable with `AOSP_MANIFEST_URL` and `AOSP_BRANCH`); the manifest includes Android 17 sources and the generic PC device tree
- One-command pipeline: `bash build/iceos.sh` (add `--sync` only on a capable Linux build host)
- Full AOSP source compilation and a bootable PC ISO have not yet been completed.

## Project status

The repository contains build-preparation scripts, a generic x86_64 development product, CI checks, and Java prototypes for IceHome, IceExplorer, IceSettings, IceDock, IceControlCenter, IceNotes, IcePDF, and IceWindow. The eight applications have compiled into debug APKs, but that does not establish hardware compatibility or a complete operating system.

No verified bootable IceOS ISO, production installer, or hardware compatibility list exists yet. The upstream PC kernel/driver sources are now part of the selected build manifest, but IceOS integration still needs a successful full build and real-hardware tests.

## Safety

- Preserve existing operating systems and user data.
- Never format or repartition a disk without explicit confirmation.
- No anti-cheat bypasses.

## Taskbar platform design

See [Launcher3 Taskbar Integration](docs/LAUNCHER3_TASKBAR_INTEGRATION.md) for the Android 17 taskbar architecture and implementation plan. The earlier SystemUI taskbar experiment is not the product integration path. Persistent system-taskbar customization is not yet complete.

## Next milestones

1. Complete IceOS product integration with the upstream generic x86_64 PC boot/kernel platform.
2. Add UEFI boot and a safe live-USB test image.
3. Validate graphics, storage, USB, keyboard, touchpad, audio, Ethernet, Wi-Fi, Bluetooth, suspend/resume, and external displays across multiple PC families.
4. Create a hardware compatibility list from actual test reports.
5. Build a non-destructive installer only after live-boot and hardware tests pass.
## Android 17 PC base validation artifact

The `Customize Android 17 PC base for IceOS` workflow downloads the pinned Android 17 PC base, applies only boot-media branding (boot-menu text and ISO volume label), validates the ISO structure, and runs bounded QEMU BIOS and UEFI smoke tests. On success it publishes the resulting **intermediate branded base ISO** as a workflow artifact. This artifact is not a full IceOS product build: it does not yet contain the complete IceOS system-app integration or the final Launcher3 Quickstep product build. See the workflow evidence and the consolidated requirements before treating it as a release.
