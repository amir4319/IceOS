# IceOS self-build on the user's Windows PC

## Purpose

This design separates a safe Windows-side hardware check from the actual Android platform build. It does not promise that a low-resource PC can compile AOSP by using a USB Linux environment.

## Current known machine

The user previously reported Windows 11, x86_64, Intel Core i5, 4 GiB RAM, a 256 GB SSD, a marketed 500 GB HDD, and Intel HD Graphics 4000. The HDD's marketed capacity is about 465 GiB as reported by many operating systems before filesystem overhead. Its actual free space must be measured; a 500 GB label does not mean 500 GiB free.

## Two distinct build paths

### A. Full Android/AOSP/Soong PC image

The current repository pipeline uses the pinned BlissOS xylobium-x86 source tree and runs the Soong iso_img target. Its strict host guard requires:

- Linux x86_64.
- standard: at least 64 GiB visible RAM.
- 16gb best-effort: at least 12 GiB visible RAM plus 24 GiB swap and one build job.
- At least 500 GiB free workspace storage.
- The complete Git, repo, compiler, Rust, Android Rust target, and ISO toolchain described in REMOTE_BUILD_RUNNER.md.

The 16gb profile is not a 4 GiB profile. Swap is not equivalent to physical RAM and does not guarantee success. The user's currently reported 4 GiB RAM and 500 GB marketed HDD do not meet the current full-build guard. A live Linux USB does not change those hardware limits.

### B. Local preparation using a prebuilt base

A lighter workflow may eventually let the user's PC collect hardware information, verify a prebuilt base image, assemble IceOS-specific configuration/assets, and prepare a non-destructive installation USB. This is not a full AOSP build. It must not be described as one.

This path is not yet a validated product pipeline. In particular, the repository's experimental ISO wrapper only places an /ICEOS payload beside a supplied base ISO; it does not install IceOS APKs into Android or patch system.img/system.sfs. It must not be used as if it produced a functioning IceOS image.

## Windows-side preflight

Run from a PowerShell window in the repository:

    powershell -NoProfile -ExecutionPolicy Bypass -File .\build\iceos_self_build_preflight.ps1

To evaluate a specific drive (replace D with the actual HDD drive letter):

    powershell -NoProfile -ExecutionPolicy Bypass -File .\build\iceos_self_build_preflight.ps1 -BuildDrive D

The script is read-only. It reports CPU, physical RAM, fixed-volume capacities, and free space. Exit code 3 means the current full-build resource guard is not met. It does not download sources, create swap, resize partitions, format disks, or change Windows.

## Safe next steps

1. Run the read-only Windows preflight and record which drive letter is the HDD and its exact free space.
2. Keep Windows and existing partitions untouched.
3. If a temporary Linux live USB is later used, boot it only as a temporary environment; do not install Linux to the internal drives.
4. Run the repository's strict Linux preflight before any large source sync.
5. If the machine fails the guard, stop before downloading the AOSP source tree. Use it for hardware inventory and development of the lightweight packaging path instead.
6. Only offer installation after a real image exists, its checksum and structure are validated, and the user explicitly chooses a target. Never partition or write an internal disk automatically.

## Current validation status

This document and the PowerShell preflight are repository-side preparation only. No full Soong build, bootable IceOS ISO, QEMU guest boot, or physical PC compatibility test is claimed by this work.
