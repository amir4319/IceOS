# IceOS installer safety design

The first installer must be designed around preserving the existing Windows installation.

## Non-destructive defaults

- Discovery and reporting must be read-only.
- Never format, repartition, resize, or overwrite a disk automatically.
- Never install or replace a bootloader without a separate, explicit user confirmation.
- Show the exact target disk, partition table, proposed changes, and expected data loss before any write operation.
- Abort if disk identity or partition layout changes after confirmation.
- Provide a recovery path and verify that Windows remains bootable.
- Prefer testing in a virtual machine and on a spare drive before a dual-boot attempt.

## Required installer stages

1. Detect firmware mode and storage devices.
2. Read and display the existing partition map without modification.
3. Validate that the selected target has sufficient unallocated space.
4. Present a human-readable change plan.
5. Require a separate confirmation immediately before each destructive operation.
6. Install only to the explicitly selected target.
7. Verify boot entries and preserve the Windows Boot Manager entry.
8. Provide rollback/recovery instructions.

## Current implementation status

This is a safety specification only. No partitioning, formatting, bootloader installation, or Windows modification code exists in the repository. An installer must not be produced until the T530 boot chain and recovery process are tested.
