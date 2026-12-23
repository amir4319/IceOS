# IceOS Architecture

## 1. Project overview

IceOS is an AOSP-based desktop operating system targeting mainstream x86_64 PCs with Intel or AMD processors.

## 2. Core platform

- AOSP-based Android platform
- BlissOS / Android-x86 generic PC device integration
- Generic x86_64 PC kernel and Mesa/DRM stack from the selected upstream manifest
- IceOS applications and desktop overlays layered as a separate product

## 3. Hardware scope

The target includes desktops, laptops, mini PCs, and supported virtual machines—not a single computer model.

The first compatibility baseline is UEFI and x86_64-v2 CPU support. The current upstream generic PC board uses Sandy Bridge-class CPU features. Intel/AMD graphics, common SATA/NVMe controllers, USB HID devices, and standard PCI/USB peripherals are prioritized. Wi-Fi, Bluetooth, audio, touch, sleep, and discrete GPUs must be tested by chipset/model.

See [PC_COMPATIBILITY.md](PC_COMPATIBILITY.md) for the live-boot matrix and current limitations.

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

- BlissOS/Android-x86 PC manifest, based on AOSP
- GitHub Actions for lightweight source validation
- Generic x86_64 PC product layered on upstream `device/generic/x86_64_tablet`
- Build revision recording through `repo manifest -r`
- Full source build and live-image validation remain pending

## 6. Boot and installation

- UEFI-first live boot
- Legacy BIOS support is not promised
- Dual boot and preservation of existing operating systems are design requirements
- Partition changes require explicit confirmation
- Live USB testing must precede installation

## 7. Graphics and devices

The upstream board configuration includes Mesa/DRM paths for Intel and AMD graphics and selected Nouveau support. This is a driver starting point, not a universal compatibility guarantee. GPU acceleration, storage, network, audio, input, power management, and external displays must be tested across multiple hardware families.

## 8. Security

- Android permission model
- Optional root configuration
- Package signature validation
- Secure update verification
- Recovery and rollback mechanisms

## 9. Development status

IceOS now has a generic PC-oriented Android build base selected in its manifest and a product overlay for its apps. No full IceOS build, verified bootable ISO, production installer, or certified hardware matrix has been completed.
