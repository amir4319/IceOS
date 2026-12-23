# IceOS System Update Architecture

Status: IceUpdater UI and fail-closed signed-bundle verifier added; not yet a working OTA installer.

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

## Signed bundle format (verifier v1)

The current verifier accepts a ZIP archive containing exactly three entries:
- `META-INF/iceos-update.json`: UTF-8 JSON, maximum 64 KiB.
- `META-INF/iceos-update.sig`: Base64-encoded 64-byte Ed25519 signature over the exact manifest bytes.
- `payload.bin`: the update payload whose size and SHA-256 are covered by the signed manifest.

Required manifest fields:
- `format_version`: string `"1"`.
- `product`: exact running `Build.PRODUCT` or `Build.DEVICE`.
- `architecture`: `"x86_64"`.
- `payload_type`: `"full"`, `"incremental"` or `"recovery"`.
- `source_fingerprint`: exact installed fingerprint for incremental payloads; `"*"` or exact fingerprint for full/recovery payloads.
- `target_build_timestamp`: must be newer than the running Android build timestamp.
- `target_version`, `channel`, `key_id`, `payload_size`, `payload_sha256`, and optional `release_notes`.

The trusted public key is expected at `/system/etc/security/iceos-release-ed25519.pub`, containing Base64-encoded X.509 SubjectPublicKeyInfo DER for Ed25519. The product makefile now copies `device/iceos/x86_64/keys/iceos-release-ed25519.pub` into that location only when the public-key file exists; otherwise the verifier fails closed. A README documents offline key handling. No production public key is currently provisioned. The manifest `key_id` is the lowercase/uppercase-insensitive SHA-256 hex fingerprint of those DER bytes. The private key must remain offline and must never be committed.

## Security and reliability

- Verify metadata and payload cryptographically before apply; HTTPS is transport security, not package authenticity.
- Keep release signing keys offline; never store private release keys in the repository or CI logs.
- Use Android Verified Boot / dm-verity-compatible images and the platform update_engine/recovery path where supported.
- Atomic staging, free-space checks, power/battery checks, resumable downloads, progress reporting, reboot coordination, post-boot health checks and rollback are required.
- Audit update attempts and failures without logging private file contents.
- Never install an OS update from a generic APK installer.
- Never weaken SELinux, signature permissions, Verified Boot, or package signer checks to make updates work.

## Current implementation status

### Implemented in source
- Added the `IceUpdater` Soong app module and launcher activity.
- Added Android `ACTION_VIEW` / `ACTION_SEND` entry points for local ZIP/octet-stream bundles, plus an in-app document picker.
- Added streamed SHA-256 calculation with an 8 GiB inspection ceiling; file bytes are not loaded into memory as a whole.
- Added `IceUpdater` to `PRODUCT_PACKAGES` in the IceOS x86_64 product.
- Added direct IceUpdater launch entries in IceSettings, IceExplorer and IceControlCenter; the updater also declares a launcher activity.
- Added an Updates tile to IceHome's desktop grid and the Ctrl+Alt+U shortcut.
- Added a ZIP bundle verifier that checks a detached Ed25519 signature over the exact manifest bytes, binds the manifest key ID to the SHA-256 fingerprint of the installed trusted public key, checks product/architecture/source fingerprint/target build timestamp, and hashes the payload before reporting verification.
- The verifier fails closed when the trusted public key is missing or malformed. The product image does not yet provision this key, so no release bundle can currently pass verification on a stock IceOS image.
- The app stages the selected file temporarily in app-private cache, inspects it, and deletes the temporary copy. It does not write partitions, invoke update_engine, or execute bundle content.

### Not implemented / not supported yet
- Supplying the production release public key, independently verifying its fingerprint, and securely managing key rotation/revocation.
- Build-time Soong compile and runtime verification tests against valid, invalid, tampered, wrong-product, wrong-architecture, stale-source and downgrade test bundles.
- Privileged updater service, policy/permission integration and progress IPC.
- update_engine or recovery backend for the actual PC partition layout.
- Notification shade/system notification entry point and persistent desktop/taskbar indicator remain outstanding; the IceHome desktop tile is now present.
- Signed full/incremental payload generation, rollback, recovery and end-to-end QEMU update test.

## Product integration gates

Before declaring this feature implemented:
1. Provision and audit offline release trust roots; implement signed metadata and payload verification.
2. Add the privileged updater service and permission policy with platform signing.
3. Add a verified update-engine/recovery backend appropriate to the actual PC partition layout.
4. Add global entry points in Settings, Explorer, Control Center, Home and notification/desktop surfaces.
5. Build and verify signed full and incremental test payloads.
6. Test wrong-signature, corrupted, wrong-device, wrong-source-build, downgrade, interrupted apply, low disk space, power loss, failed first boot and rollback cases.
7. Demonstrate a complete update on a disposable QEMU disk and preserve a recovery route.
8. Only then list manual OS update as supported.
