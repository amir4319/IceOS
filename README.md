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

Low-Resource Build

A separate GitHub Actions workflow builds the eight IceOS application modules into debug APKs without requiring a local AOSP build machine. See [Low-Resource Build Guide](docs/LOW_RESOURCE_BUILD.md). This produces APKs only, not a bootable ISO or a full AOSP image.

Build Infrastructure

- GitHub Actions for lightweight CI
- Dedicated Linux cloud build host planned
- Registered `iceos_x86_64-userdebug` product based on the upstream generic x86_64 emulator configuration, with Android 17 desktop-windowing feature configuration\n- AOSP manifest baseline: `android17-release` (overridable with `AOSP_BRANCH`)
- One-command pipeline: `bash build/iceos.sh` (add `--sync` only when ready for the large AOSP download)
- Full AOSP source compilation has not yet been run; T530 bare-metal support remains unimplemented

Project Status

The repository now contains build-preparation scripts, a registered generic x86_64 development product with an AOSP desktop-windowing overlay, CI checks (including Java compilation against the Android 35 SDK), and Java source prototypes for IceHome, IceExplorer, IceSettings, IceDock, IceControlCenter, IceNotes, IcePDF, and IceWindow. These application modules have not yet been compiled against AOSP or tested on the T530. No bootable ISO or complete OS image has been produced yet.

Safety

- Preserve existing Windows installation.
- Never format partitions without explicit confirmation.
- No anti-cheat bypasses.

Taskbar Platform Design

See [Launcher3 Taskbar Integration](docs/LAUNCHER3_TASKBAR_INTEGRATION.md) for the Android 17 taskbar architecture and implementation plan. The earlier [SystemUI taskbar experiment](docs/AOSP_TASKBAR_INTEGRATION.md) is superseded and is not the product integration path. No persistent IceOS taskbar customization has been implemented yet.

Next Milestones

1. Synchronize AOSP sources on a capable Linux build host
2. Stage the IceOS modules and registered x86_64 product with `build/stage_apps_into_aosp.sh`
3. Run `build/build_aosp_x86_64.sh` and fix any Soong/product integration issues
4. Boot-test the development image in a compatible emulator
5. Collect and verify actual T530 hardware information
6. Develop and validate a separate T530 kernel, boot chain, and installer
