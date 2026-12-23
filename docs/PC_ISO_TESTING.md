# IceOS PC ISO validation

This gate is for a real ISO produced from a completed generic x86_64 PC build. It must never be run against a placeholder file or a raw `system.img`.

## Structural validation

Install `xorriso` and `file`, then run:

```bash
bash build/validate_pc_iso.sh /path/to/IceOS-x86_64.iso
```

The validator checks:
- The input is a non-empty ISO9660 image.
- xorriso can read its El Torito boot catalog.
- The UEFI removable-media fallback loader `EFI/BOOT/BOOTX64.EFI` exists.

The validator does not create an ISO. The current AOSP build helper validates `system.img`; it does not yet package a bootable PC ISO. ISO packaging must be connected to the exact boot-image/installer tooling provided by the pinned BlissOS xylobium-x86 source tree after that source tree has been synchronized and inspected. Do not substitute a generic `genisoimage` command: Android-x86/BlissOS boot media needs its matching boot configuration and files.

## Virtual-machine and physical boot tests

After structural validation:
1. Boot the ISO in QEMU/KVM with UEFI firmware (OVMF), a disposable virtual disk or no writable disk, and network disabled for the first boot.
2. Confirm that the boot menu appears, Android reaches the lock/home screen, and keyboard/mouse input works.
3. Repeat with legacy BIOS only if that boot mode is intentionally supported by the selected upstream boot chain.
4. Test live boot from USB on real hardware without selecting installation or writing to internal storage.
5. Record firmware mode, CPU, GPU, display, input, storage, network and audio outcomes per machine.

A QEMU process that merely stays open is not proof of a successful OS boot. A screenshot or serial/console evidence of the completed boot and a recorded input test are required before marking the VM boot test as passed.

## Safety and status

- No installer or partition-writing test is part of this gate.
- Never point a test at a user's internal disk.
- Do not claim general PC compatibility from a single VM.
- CI tests the validator using mocked ISO tooling. Those fixtures are not real ISO files and do not count as boot tests.
- No verified IceOS ISO currently exists. Full AOSP source sync/build and ISO packaging remain blocked until a suitable Linux build host and the upstream packaging scripts are available.
