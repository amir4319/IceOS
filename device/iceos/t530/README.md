# ThinkPad T530 device bring-up

This directory reserves the device-specific integration point. It intentionally does not contain a guessed BoardConfig, kernel, partition map, boot image, or installer.

## Known target profile

The project README currently identifies the first target as a Lenovo ThinkPad T530 with Intel Core i5, Intel HD Graphics 4000, 4 GB RAM, and a 256 GB SSD. T530 configurations vary; these values must be confirmed from the actual machine.

## Required evidence before device configuration

1. Run `build/collect_t530_hardware.sh` from Linux on the target machine.
2. Record CPU model, PCI IDs, graphics device, Wi-Fi chipset, audio codec, storage controller, USB controllers, and firmware mode.
3. Remove serial numbers, MAC addresses, UUIDs, and other personal/device identifiers before sharing the report.
4. Identify a compatible x86_64 kernel and verify the required drivers.
5. Establish a reproducible boot chain for both UEFI and, if required, legacy BIOS.
6. Build and test graphics, input, Wi-Fi, audio, suspend/resume, external display, and storage before attempting installation.

## Separation from the first x86_64 product

The repository also has a separate `device/iceos/x86_64` development product. That product inherits the generic AOSP emulator configuration only. It is not a substitute for this T530 bring-up directory and must not be described as T530 support.

## Current status

No T530-specific kernel configuration, device tree, product makefile, BoardConfig, boot image, or bootable installer exists yet. Do not add guessed hardware IDs or claim support until verified on the actual device.
