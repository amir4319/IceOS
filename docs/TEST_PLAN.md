# IceOS validation plan

## Stage A — repository checks
- CI verifies required files and metadata.
- CI runs shell syntax checks and application source validation.

## Stage B — AOSP source
- Initialize the selected AOSP manifest on a capable Linux host.
- Sync sources only after confirming free disk and network capacity.
- Record manifest branch and revision for reproducibility.

## Stage C — full PC product build
- Run `build/build_aosp_x86_64.sh` on a host that passes strict preflight.
- Preserve build logs, manifest revision, build fingerprint, and product output.
- Validate `system.img` with `build/validate_aosp_output.sh`.
- Do not treat product output as a bootable ISO or installer.

## Stage D — ISO packaging and validation
- Inspect the pinned BlissOS xylobium-x86 tree for its supported PC ISO packaging scripts after source sync.
- Package using the matching upstream boot files, kernel, initrd, and boot configuration; do not improvise a generic ISO.
- Run `build/validate_pc_iso.sh PATH_TO_ISO` to check ISO9660, El Torito, and UEFI fallback-loader structure.
- Boot the ISO in QEMU/KVM with OVMF and record evidence of the completed OS boot and working input.
- Continue to physical live-USB testing only after the VM test passes; never select installation or write to internal storage.

## Stage E — generic PC hardware survey
- Collect anonymized inventory reports from multiple Intel- and AMD-based PCs.
- Include different desktop, laptop, and mini-PC families.
- Record firmware mode, CPU family, GPU, storage, Ethernet/Wi-Fi, audio, and input devices.
- Remove serial numbers, MAC addresses, disk UUIDs, and other unique identifiers before sharing.

## Stage F — PC enablement
- Develop a generic x86_64 PC kernel and UEFI boot configuration.
- Validate live USB boot without writing to internal storage.
- Verify graphics, input, storage, network, audio, suspend/resume, thermal behavior, and external displays.
- Track results per device and per component; do not infer support for untested hardware.

## Stage G — installer/recovery
- Build a removable-media installer only after Stage E passes on multiple PC families.
- Default to non-destructive live/test mode.
- Require explicit user confirmation before any disk write.
- Provide recovery/rollback documentation.

A stage is complete only when its test evidence is recorded. Documentation and CI success do not count as hardware or boot validation.
