# IceOS — Consolidated Product Requirements
Version: 1.0
Date: 2026-12-23
Status: Product baseline / implementation checklist

This document consolidates the user's requirements and corrections from the numbered IceOS design/build conversations. It distinguishes confirmed user requirements from implementation decisions and from features that are still proposals. It is the product-level source of truth for subsequent IceOS work. A requirement appearing here is not evidence that the feature has already been implemented or tested.

## 1. Product identity and foundation

- Product name: **IceOS**.
- Build an Android-based desktop/tablet operating system, not merely a collection of separately installed APKs.
- Use the latest practical Android/AOSP-compatible base available to the project; the current integration effort is based on an Android 17 / LineageOS PC image.
- The intended product is a hybrid Android desktop/tablet experience, with a modern visual language inspired by HarmonyOS tablet UI and MagicOS.
- The system must ultimately be installable directly to a computer's storage and also bootable from USB for testing.
- IceOS applications and system integrations must be included in the OS image/product build, not left as a manual post-install APK installation task.

## 2. Hardware compatibility

User requirement:
- Target the broadest practical range of computers; do not design IceOS only around the user's own laptop.
- Support x86_64 PCs, with Intel and AMD hardware as the intended broad target.
- Support both legacy BIOS and UEFI boot paths.
- Detect available hardware and select compatible drivers/configuration automatically where possible.
- Provide a fallback/basic graphics compatibility path when accelerated graphics drivers are unavailable.
- Hardware detection and compatibility policy must be integrated coherently with the kernel, init, and IceOS product configuration—not exist only as a disconnected proposal.

Known test reference, not the product minimum:
- Lenovo ThinkPad T530, Intel Core i5 3rd generation, Intel HD Graphics 4000, 4 GB RAM, SSD.
- The user's computer must not become the sole hardware compatibility target.
- Do not assume RAM or SSD upgrades; none were approved.

Engineering note:
- "Works on all computers" is an aspiration, not a technically guaranteeable claim. Maintain a compatibility matrix and test representative Intel/AMD systems, graphics paths, storage controllers, firmware modes, and peripherals. Clearly document unsupported hardware.
- The current user's 4 GB Windows machine is not a realistic full-AOSP build host. Do not prescribe buying RAM, a paid server, or permanently installing Ubuntu as a prerequisite. Prefer a lightweight integration/build strategy and available no-cost CI for bounded checks; do not claim a full AOSP build occurred unless it actually did.

## 3. User interface and desktop experience

- Modern tablet-oriented interface inspired by HarmonyOS and MagicOS; avoid an outdated Android desktop appearance.
- Provide a desktop/home surface with a coherent launcher, app launching, task switching, system status, and desktop navigation.
- Persian RTL must be supported throughout the UI, including layout direction, text alignment, dates and clock presentation. LTR languages must remain usable.
- Provide light/dark appearance support and consistent system styling.
- Desktop windows/workspaces are part of the planned experience; support multitasking and switching between running apps.
- Include a start/app-launch surface and a taskbar/dock integrated with desktop behavior.

### 3.1 Dock / taskbar

- The bottom bar should resemble the dock on HarmonyOS tablets.
- Visual direction: floating translucent/glass-like dock, rounded capsule/container, clearly spaced app icons, running-app indication, and system status area.
- Keep the dock visually modern and integrated with the rest of the shell.
- Architecturally, use the existing Android Launcher3 Quickstep taskbar as the host. Do not add a competing second taskbar window in SystemUI.
- IceDock pins should feed the real Launcher3 hotseat/taskbar model, preserve Launcher3's recent/running-task behavior, profile identity, lifecycle and overflow handling.
- Any proposed hover magnification or blur/transparency effect is a visual enhancement, not a reason to create a separate taskbar implementation.

### 3.2 Explorer and storage

- Include a dedicated IceExplorer file manager in the OS.
- IceExplorer must identify and handle a broad range of file formats and storage volumes.
- Provide storage browsing and file operations appropriate to a desktop OS.
- Recognize common disk/filesystem formats where supported by the Android kernel and userspace; report unsupported or read-only formats clearly rather than pretending they are writable.
- External drives and removable storage should be handled safely.

## 4. Included IceOS applications

The current application suite/preview inventory contains these eight app identities:
- IceHome
- IceExplorer
- IceSettings
- IceDock
- IceControlCenter
- IceNotes
- IcePDF
- IceWindow

These are product components intended to become integrated parts of IceOS. Existing preview APKs are prototypes/preview artifacts and are not, by themselves, proof of system-image integration or final functionality.

Expected responsibilities:
- IceHome: home/desktop and app launching.
- IceExplorer: file and storage management.
- IceSettings: system settings and configuration.
- IceDock: dock pin management/provider; its data contract must remain protected.
- IceControlCenter: quick system controls such as Wi-Fi and Bluetooth where the platform supports them.
- IceNotes: notes.
- IcePDF: PDF viewing.
- IceWindow: window/workspace experience.

## 5. Android app and game compatibility

- Retain Android application compatibility as a core benefit of the OS.
- The user explicitly named Call of Duty Mobile as a compatibility target.
- Do not claim that a particular game works until its graphics, input, anti-cheat, ABI, Google services (if required), and actual launch/gameplay behavior have been tested on the target hardware.
- Prefer standard Android app compatibility and avoid unsupported promises about every game or peripheral.

## 6. Security, permissions and package integrity

- System and included applications must have validated package IDs, manifests, signing configuration and permissions.
- Keep preview/debug apps clearly separated from final production system apps.
- Use platform signing only for components that genuinely require platform-level trust; do not grant privileged status unnecessarily.
- IceDock's provider is read-only and protected by the signature permission `com.iceos.permission.READ_DOCK_STATE`; the consuming Launcher3 component must have a compatible signing identity.
- Preserve Android user/profile boundaries when resolving pinned apps and deduplicating taskbar entries.
- Do not weaken signature permissions or bypass Android's package/security model merely to make integration appear to work.

## 7. Build, installation, and release

- Produce a real bootable PC image, not just an HTML mockup or APK bundle.
- USB boot testing is required before describing an image as boot-tested.
- Validate both BIOS and UEFI paths.
- Installation to internal storage must be supported by the eventual installer, with clear disk selection and safeguards against accidental data loss.
- Keep the build repeatable and document exact source revisions, checksums, build configuration, and test evidence.
- The current Android 17 PC base image is a starting point only. Rebranding/repacking its boot media is not equivalent to compiling and integrating the complete IceOS product.
- The complete product requires the IceOS apps to be staged/integrated into the Android product image and the real Launcher3 Quickstep changes to be included in the built system.
- Do not describe a base-media QEMU boot as a successful Android desktop boot.
- Do not describe Java compilation against API stubs as a full Soong/Quickstep compile.

## 8. IceOS Studio and update management

User-selected direction:
- Provide **IceOS Studio** as a simple, modern, HarmonyOS-inspired project/control dashboard rather than reproducing Android Studio's complexity.
- Project management should be straightforward and manual; do not make built-in AI a dependency.
- Keep release channels: Stable, Beta, and Developer Preview.
- Planned release-management capabilities include signed packages, health checks, staged rollout, changelogs, and rollback to the previous stable release. These remain implementation requirements until verified in the product.

## 9. Preview and honest capability boundaries

- A full-system HTML preview is useful for reviewing the visual direction and interaction flow.
- The HTML preview is a browser simulation only. It cannot provide actual Android hardware services, kernel drivers, native storage access, real Wi-Fi/Bluetooth control, or a bootable OS.
- Keep prototype, source-level validation, APK preview, image repack, full system build, and real-hardware runtime validation as distinct evidence levels.
- Never mark a feature complete solely because it appears in the HTML preview.

## 10. Explicit exclusions and constraints

- Do not make the user's exact laptop specifications the system's design ceiling.
- Do not require a paid dedicated server, credit card, RAM upgrade, or permanent Ubuntu installation as the only route forward.
- Cloud storage (Dropbox/Google Drive) is not a substitute for an active build machine or build workspace.
- Do not replace the requested integrated OS with a collection of separately installed apps.
- Do not create a second SystemUI taskbar alongside Launcher3 Quickstep.
- Do not make built-in AI mandatory in IceOS Studio.
- Do not state that broad hardware compatibility, game compatibility, complete AOSP compilation, final ISO generation, or real desktop runtime testing has passed without corresponding evidence.

## 11. Implementation status snapshot at document creation

The following are known project facts at the time this specification was written:
- Eight app preview APKs had previously been built and signature-identity checks passed; they were not yet proven integrated into the Android system partition.
- A browser HTML preview exists as a simulation, not as the OS itself.
- Android 17 PC base media (~2.87 GB) was downloaded and checksum-verified in the customization workflow.
- Launcher3 Quickstep integration scripts and source-level tests exist. The upstream patch compatibility and Java bridge fixture checks passed.
- A previous workflow run passed bounded QEMU BIOS and UEFI boot smoke tests for the base/customized boot media. This does not prove a full Android desktop boot.
- The newer workflow run `51329167320` had reached the bounded QEMU BIOS/UEFI smoke-test step; its final outcome was not yet known when this document was authored.
- Full Launcher3/Quickstep Soong compilation, integrated product-image build, and booted desktop runtime validation remain outstanding.

## 12. Acceptance checklist

A release must not be called a complete IceOS desktop release until the applicable items below have evidence:
1. Product image contains the intended IceOS apps as integrated system/product components.
2. IceHome launches and provides the desktop/app-launch experience.
3. IceDock pins appear in the existing Launcher3 Quickstep taskbar, with correct icons, labels, profiles, ordering, lifecycle and recent-app behavior.
4. IceExplorer browses supported internal and removable storage and reports filesystem limitations accurately.
5. IceSettings and IceControlCenter operate real platform settings/services where permissions allow.
6. Window/workspace behavior works on the actual built image.
7. Persian RTL and dark/light appearance are verified on-device/in-VM.
8. BIOS and UEFI boot paths are tested.
9. Installation flow is tested safely on a disposable target disk/VM.
10. Representative hardware compatibility tests are recorded, including a fallback graphics path.
11. Android app compatibility is tested; Call of Duty Mobile is reported only with actual test evidence.
12. Package signatures, permissions, and user/profile isolation are validated.
13. Build provenance, checksums, limitations and known issues are published.


## Global manual system updates

IceOS must provide a single trusted manual update pipeline reachable from every normal UI surface (desktop, Settings, Explorer, Control Center, notifications and app launcher). Local update bundles are staged and verified centrally; UI surfaces never write partitions. Support signed full and incremental OS payloads, offline/recovery packages where supported, and separately managed signed app updates. Verify product, architecture, source fingerprint, version, signer, digest and package integrity before applying. Use update_engine with A/B slot verification and rollback where available; on non-A/B PC layouts use a recovery/offline path only when a safe rollback strategy exists. Preserve user data by default. Stable/Beta/Developer Preview channels use separately signed release metadata. A global entry point does not grant root privileges to ordinary apps; system-wide updates require authorized administrator approval. See `docs/ICEOS_UPDATE_SYSTEM.md`. This is a product requirement, not a claim that the updater is already implemented.
