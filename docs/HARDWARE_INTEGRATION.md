# IceOS generic-PC hardware integration

## What is integrated

The IceOS x86_64 product now stages a vendor init service, a read-only hardware inventory script, and a machine-readable compatibility policy. The inventory runs once after Android reports boot completion and writes a non-unique hardware summary to:

`/data/vendor/iceos/hardware/summary.txt`

It reports CPU architecture, kernel, firmware mode, system vendor/model, RAM, PCI vendor/device/class IDs, input names, and USB vendor/product IDs. It intentionally does not collect serial numbers, MAC addresses, disk UUIDs, or user files.

## Kernel boundary

The selected BlissOS xylobium-x86 manifest supplies the Zenith x86_64 kernel. IceOS must preserve that upstream kernel/device integration rather than replacing its defconfig with a guessed generic configuration. The candidate capability fragment is:

`kernel/iceos/x86_64/iceos_pc_defconfig.fragment`

It is a reviewable baseline, not automatically merged into the upstream kernel. After a kernel build, validate the resulting config with:

```bash
bash build/verify_iceos_kernel_config.sh --config /path/to/kernel/.config
```

The required symbols cover x86_64, PCI, ACPI/EFI, DRM, input/HID, USB, SATA/AHCI, NVMe, SCSI, and firmware loading. Wi-Fi, Bluetooth, and audio symbols are reported as optional because exact driver availability varies by hardware and upstream kernel configuration.

## Product and init integration

`device/iceos/x86_64/device.mk` installs:
- `init.iceos.hardware.rc` into vendor init configuration.
- `iceos-hw-init.sh` into `/vendor/bin`.
- `hardware-policy.json` into `/vendor/etc/iceos`.

The init service is disabled by default, starts once after `sys.boot_completed=1`, and performs read-only enumeration. It does not load arbitrary kernel modules, alter boot parameters, mount disks, partition storage, or change security policy.

## Validation

- Shell syntax: `sh -n device/iceos/x86_64/iceos-hw-init.sh`
- Kernel checker syntax: `bash -n build/verify_iceos_kernel_config.sh`
- Policy JSON: `python3 -m json.tool device/iceos/x86_64/hardware-policy.json`
- Kernel config check: `bash build/verify_iceos_kernel_config.sh --config ...`

A source-level integration is not a full AOSP/Soong build. The init service, vendor file placement, SELinux policy, and runtime output must still be verified in a built image. No physical PC compatibility is claimed until tested.
