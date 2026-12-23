# IceOS PC ISO build and validation

The pinned BlissOS xylobium-x86 manifest includes Ananda-Aropa at `bootable/aaropa`. Its Android makefile supplies the ISO target and the BIOS/UEFI hybrid layout. IceOS uses that upstream PC boot chain rather than wrapping `system.img` in a generic ISO.

## Build a real ISO

On a capable Linux build host with the fully synchronized source tree:

```bash
bash build/build_pc_iso.sh --workspace "$HOME/iceos-aosp" --jobs 8
```

The script:
- Enforces the strict PC build-host preflight before source preparation or compilation.
- Checks the synced Ananda-Aropa integration and refuses to delete or overwrite a conflicting `bootable/newinstaller` tree.
- Fetches the Ananda-Aropa installer assets using its pinned manifest integration.
- Changes only the two exact local ISO branding assignments in `bootable/aaropa/Android.mk` from BlissOS to IceOS, and refuses unexpected upstream content.
- Stages IceOS apps and Launcher3 integration, selects `iceos_x86_64-userdebug`, and runs `m iso_img`.
- Validates the single resulting ISO before publication, then publishes it as `out/target/product/x86_64_tablet/IceOS-x86_64.iso` without overwriting an existing image, and records its SHA-256 hash.

The installer flavor defaults to `bliss`; `--installer-source bass` selects the alternate Ananda-Aropa flavor. This changes installer assets, not the IceOS Android product. The script does not repartition or write to attached disks.

## Structural validation

```bash
bash build/validate_pc_iso.sh /path/to/IceOS-x86_64.iso
```

The validator checks:
- The input is a non-empty ISO9660 image.
- xorriso can read the El Torito boot catalog.
- Both BIOS and UEFI El Torito boot entries are present, matching the upstream Ananda-Aropa hybrid ISO recipe.

CI tests the validator and build-script argument guards with fixtures. Those fixtures are not real ISO files and do not count as successful AOSP builds.

## Boot tests

After a real ISO passes structural validation:
1. Boot it in QEMU/KVM with UEFI firmware and a disposable virtual disk (or no writable disk).
2. Confirm that the boot menu appears, Android reaches the lock/home screen, and keyboard/mouse input works.
3. Record the VM configuration and boot evidence.
4. Only then proceed to read-only/live USB testing on physical PCs; never select installation or partition editing during compatibility tests.

A QEMU process that merely stays open is not proof of a successful OS boot. A screenshot or serial/console evidence of the completed boot and a recorded input test are required before marking the VM boot test as passed.

## Current status and limits

- The repository contains the build and validation pipeline, but no real IceOS ISO has been produced in this session.
- The latest GitHub-hosted CI runner has 15 GiB RAM and 86 GiB free disk, while IceOS's strict source-build guard requires 64 GiB RAM and 500 GiB free disk. CI therefore validates scripts and app source only; it is not the AOSP build host.
- The user's previously reported Windows PC has 4 GiB RAM and cannot perform this full build.
- Full AOSP sync/build, actual ISO creation, QEMU boot, and physical hardware testing remain pending until a capable Linux build host is available.
- Do not claim general PC compatibility from a single VM or a structural ISO check.
