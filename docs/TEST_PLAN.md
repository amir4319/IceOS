# IceOS validation plan

## Stage A — repository checks
- CI verifies required files.
- CI runs `bash -n` on build scripts.

## Stage B — AOSP source
- Initialize the selected AOSP manifest on Linux.
- Sync sources only after confirming free disk and network capacity.
- Record manifest branch and revision for reproducibility.

## Stage C — prototype build
- Run `build/build_aosp_x86_64.sh`.
- Preserve build logs and build fingerprint.
- Treat output as emulator/development output, not a PC installer.

## Stage D — ThinkPad T530 hardware
- Run `build/collect_t530_hardware.sh` from Linux.
- Review identifiers before sharing the report.
- Confirm CPU, firmware mode, GPU PCI ID, storage, Wi-Fi and audio hardware.

## Stage E — PC enablement
- Develop a dedicated x86_64 kernel and device configuration.
- Validate boot from USB in UEFI and legacy modes.
- Verify graphics, input, storage, network, audio, suspend and thermal behavior.

## Stage F — installer/recovery
- Build a removable-media installer only after Stage E passes.
- Default to non-destructive live/test mode.
- Require explicit user confirmation before any disk write.
- Provide recovery/rollback documentation.

A stage is complete only when its test evidence is recorded. Documentation and CI success do not count as hardware or boot validation.
