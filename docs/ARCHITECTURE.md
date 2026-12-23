IceOS Architecture

1. Project Overview

IceOS is an AOSP-based desktop operating system designed for x86_64 computers.

2. Core Platform

- Android Open Source Project (AOSP)
- x86_64 architecture
- Linux kernel adapted for PC hardware
- Android application compatibility

3. Hardware Targets

Initial reference device:

- Lenovo ThinkPad T530
- Intel Core i5
- Intel HD Graphics 4000
- 4 GB RAM
- 256 GB SSD

Future targets:

- Intel x86_64
- AMD x86_64
- Desktop computers and laptops

4. System Components

- IceHome: Home screen and launcher
- IceDesktop: Desktop environment
- IceDock: Application dock
- IceExplorer: File manager
- IceSettings: System settings
- IceControl Center: Quick settings
- IceNotification: Notification center
- IceWindow: Multi-window launch controller prototype; full privileged WindowManager integration remains planned
- IceInstaller: Graphical installer
- IceRecovery: Recovery environment
- IceUpdate: System updates
- IceDriver Center: Driver management

5. Build Infrastructure

- GitHub for source management
- GitHub Actions for lightweight validation
- Dedicated Linux cloud build host planned
- AOSP source synchronization
- Reproducible build metadata

6. Boot and Installation

- UEFI support planned
- Legacy BIOS support to be investigated
- Dual boot with Windows
- Partition changes require explicit confirmation

7. Graphics

Intel HD Graphics 4000 is the first graphics target.
Graphics acceleration and driver compatibility must be verified before release.

8. Security

- Android permission model
- Optional root configuration
- Package signature validation
- Secure update verification
- Recovery and rollback mechanisms

9. Development Status

Architecture specification only. Hardware integration, kernel adaptation, and bootable image generation remain future tasks.
