# IceOS Architecture

## 1. Project overview

IceOS is an AOSP-based desktop operating-system project targeting mainstream x86_64 personal computers with Intel or AMD processors.

## 2. Core platform

- Android Open Source Project (AOSP)
- x86_64 architecture
- PC-oriented Linux kernel and driver integration (not yet implemented)
- Android application compatibility

## 3. Hardware scope

The target is a broad range of desktops, laptops, mini PCs, and virtual machines—not a specific ThinkPad or other single model.

Initial compatibility work prioritizes:
- UEFI boot on standard x86_64 systems
- Intel and AMD CPUs
- Intel/AMD integrated graphics with a safe fallback display mode
- SATA/AHCI, NVMe, USB storage and common USB input
- Common Ethernet, Wi-Fi, Bluetooth, and HDA/USB audio devices

Hardware support remains unverified until each component passes the test matrix in [PC_COMPATIBILITY.md](PC_COMPATIBILITY.md). Discrete GPUs, legacy BIOS, suspend/resume, and unusual wireless chipsets require separate validation.

## 4. System components

- IceHome: home screen and launcher
- IceDesktop: desktop environment
- IceDock: application dock
- IceExplorer: file manager
- IceSettings: system settings
- IceControl Center: quick settings
- IceNotification: notification center
- IceWindow: multi-window launch controller prototype
- IceInstaller: graphical installer (planned)
- IceRecovery: recovery environment (planned)
- IceUpdate: system updates (planned)
- IceDriver Center: driver management (planned)

## 5. Build infrastructure

- GitHub source management and lightweight CI
- AOSP source synchronization
- Reproducible build metadata
- Generic x86_64 emulator product for early development
- A real PC kernel, bootable live image, and installer remain future work

## 6. Boot and installation

- UEFI first
- Legacy BIOS support to be investigated
- Dual boot and existing-OS preservation are design requirements
- Partition changes require explicit confirmation
- Live USB testing must precede installation

## 7. Graphics and devices

Intel and AMD integrated graphics are the first compatibility focus. GPU acceleration, storage, network, audio, input, power management, and external display support must be verified across multiple hardware families before release.

## 8. Security

- Android permission model
- Optional root configuration
- Package signature validation
- Secure update verification
- Recovery and rollback mechanisms

## 9. Development status

The repository contains application prototypes and an AOSP generic x86_64 emulator development product. It does not yet contain a complete PC kernel/driver bundle, bare-metal boot chain, live ISO, or installer.
