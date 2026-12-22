IceOS

IceOS is an AOSP-based x86_64 desktop operating system.

Target Device

- Lenovo ThinkPad T530
- Intel Core i5
- Intel HD Graphics 4000
- 4 GB RAM
- 256 GB SSD

Architecture

- Pure AOSP base
- x86_64 architecture
- HarmonyOS-inspired IceOS interface
- Desktop, tablet and gaming profiles

Build Infrastructure

- GitHub Actions for lightweight CI
- Dedicated Linux cloud build host planned
- AOSP compilation is not yet configured

Project Status

The repository now contains build-preparation scripts, a registered generic x86_64 development product, CI checks (including Java compilation against the Android 35 SDK), and Java source prototypes for IceHome, IceExplorer, IceSettings, IceDock, IceControlCenter, IceNotes, and IcePDF. These application modules have not yet been compiled against AOSP or tested on the T530. No bootable ISO or complete OS image has been produced yet.

Safety

- Preserve existing Windows installation.
- Never format partitions without explicit confirmation.
- No anti-cheat bypasses.

Next Milestones

1. Repository initialization
2. CI setup
3. AOSP source synchronization
4. T530 hardware investigation
5. Kernel and device integration
6. First bootable build
