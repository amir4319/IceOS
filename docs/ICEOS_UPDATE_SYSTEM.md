# IceOS System Update Architecture

Status: design contract; not yet a working OTA installer.

## User-facing requirement

IceOS must accept a locally supplied, manually downloaded update bundle from every normal UI surface (IceSettings, IceExplorer, IceControlCenter, IceHome, notifications, and the desktop). The entry point is global; the actual privileged installation is centralized in one trusted system updater. No surface performs privileged writes itself.

## Supported update classes

1. **Full OS image**: complete signed release for the exact IceOS product/partition layout.
2. **Incremental OS image**: signed delta whose declared source build fingerprint and partition metadata exactly match the installed build.
3. **Recovery/offline package**: signed package staged for the next recovery/offline update session when seamless update is unavailable.
4. **Application bundle**: separately signed APK/APKS updates, installed through Android PackageInstaller with package identity, signer lineage, version and downgrade checks. App updates must never masquerade as OS updates.

## Manual installation flow

- Any UI surface can invoke the same exported, permission-protected update entry point or share a local bundle using ACTION_SEND/ACTION_VIEW.
- IceExplorer can hand off a selected file; notifications and desktop shortcuts open the same IceUpdater screen.
- The user sees product, target build, source build constraint, version, package type, size, signer identity, release notes and required reboot before approval.
- The updater copies the chosen file into app-private staging, computes SHA-256, parses bounded metadata, and verifies the complete package signature against IceOS release trust roots before any apply operation.
- Reject corrupted, unsigned, wrongly signed, wrong-product, wrong-architecture, incompatible-source, expired/blocked, downgrade and malformed packages. Never bypass verification because the user selected a local file.
- OS payloads are applied only by the platform update engine / recovery mechanism. The UI app must not write raw partitions or execute package-provided scripts.
- For A/B devices, use update_engine payload application and verify the newly booted slot before marking it successful. Keep the previous slot available for automatic rollback.
- For non-A/B PC layouts, use a supported recovery/offline updater with an explicit backup and rollback plan. If the partition layout cannot guarantee a safe rollback, refuse unattended installation and clearly explain the limitation.
- Preserve user data by default. Any update requiring data wipe or repartitioning must be a separate, explicit, high-friction operation and is not part of ordinary manual updates.

## "Every system level" behavior

The update action is globally reachable regardless of the current desktop/app/window, but it does not grant administrator/root privileges to arbitrary apps or users. One trusted updater service owns staging, verification, policy, apply, progress and recovery. Unprivileged UI components only submit a content URI and display status. Multi-user/profile boundaries are enforced; an update is system-wide and requires an authorized device-owner/primary system administrator approval.

## Release channels and policy

Stable, Beta and Developer Preview channels are selectable in IceSettings. Each channel uses separately signed metadata and explicit version ordering. Stable is the default. Channel changes never silently downgrade the OS. A release manifest includes product, architecture, build fingerprint, version, channel, payload type, size, SHA-256, signer/key ID, minimum updater version, source-build constraints, release notes and rollback compatibility.

## Security and reliability

- Verify metadata and payload cryptographically before apply; HTTPS is transport security, not package authenticity.
- Keep release signing keys offline; never store private release keys in the repository or CI logs.
- Use Android Verified Boot / dm-verity-compatible images and the platform update_engine/recovery path where supported.
- Atomic staging, free-space checks, power/battery checks, resumable downloads, progress reporting, reboot coordination, post-boot health checks and rollback are required.
- Audit update attempts and failures without logging private file contents.
- Never install an OS update from a generic APK installer.
- Never weaken SELinux, signature permissions, Verified Boot, or package signer checks to make updates work.

## Product integration gates

Before declaring this feature implemented:
1. Add IceUpdater app/service modules and privileged permission policy with platform signing.
2. Add a verified update-engine/recovery backend appropriate to the actual PC partition layout.
3. Add global entry points in Settings, Explorer, Control Center, Home and notification/desktop surfaces.
4. Build and verify signed full and incremental test payloads.
5. Test wrong-signature, corrupted, wrong-device, wrong-source-build, downgrade, interrupted apply, low disk space, power loss, failed first boot and rollback cases.
6. Demonstrate a complete update on a disposable QEMU disk and preserve a recovery route.
7. Only then list manual OS update as supported.

Current implementation status: this document records the required architecture. The current IceOS branch does not yet contain a working IceUpdater app, privileged updater service, signed OTA payload generator, or end-to-end update/rollback test.