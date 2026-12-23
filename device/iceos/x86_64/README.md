# IceOS x86_64 development product

This is the registered AOSP development/emulator product used for early app and framework integration.

## Build target

`iceos_x86_64-userdebug`

It inherits upstream `aosp_x86_64`. This is useful for emulator and source-integration work, but it is **not** a generic bare-metal PC image. It does not yet include a PC boot chain, a validated PC kernel/driver set, a live-USB image, or an installer.

## Project hardware direction

IceOS is intended for mainstream 64-bit Intel and AMD PCs, not one specific laptop. The separate generic-PC platform work must provide UEFI boot, storage and graphics drivers, input, networking, audio, power management, and safe installation. See [PC compatibility](../../../docs/PC_COMPATIBILITY.md).

Do not advertise support for a hardware component until it has been tested on real hardware.

## Stage into an AOSP tree

From this repository:

`bash build/stage_apps_into_aosp.sh --aosp-root /path/to/aosp`

The staging script copies this product directory into `device/iceos/x86_64`, copies the eight application modules into `vendor/iceos/apps`, and generates the application package makefile.

Then run the build helper from this repository with `AOSP_WORKSPACE` set to the same AOSP tree.
